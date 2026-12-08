<#
.SYNOPSIS
    Every script scripts/load-check.ps1 names, check or test, is a step of
    .github/workflows/check.yml, or is on this script's list of scripts CI cannot run. Those are
    this repository's own scripts it runs, before the game or, as tests/missing-assets.ps1, on it.

.DESCRIPTION
    docs/agents/checks.md asks that a script added to those load-check.ps1 runs before the game get
    a CI step too, unless it needs a game install. On PR #79 the count of those scripts stood in
    four files, and one was missed until review; this holds the rule itself. The shared lints
    load-check.ps1 runs from vendor/, strict-list-check.ps1 and help-check.ps1, are not
    tests/<name>.ps1, so this does not read them: their steps in check.yml are kept by hand (#75).

    The scripts load-check.ps1 names are the strings in it, constant or expandable, that name
    tests/<name>.ps1 or tests\<name>.ps1, read from the parser, so its help text does not
    count: Join-Path $PSScriptRoot 'tests/<name>.ps1', "$PSScriptRoot/tests/<name>.ps1" and
    pwsh -File scripts/tests/<name>.ps1 are each seen. A path joined from parts, as
    Join-Path $PSScriptRoot 'tests' '<name>.ps1', or with its name held in a variable, as
    "tests/$t.ps1", is not; load-check.ps1 calls each the first way. A string naming a script
    that nothing runs counts as run.

    A script is in CI where a line of the workflow, with its # comment cut, holds
    -File scripts/tests/<name>.ps1. A line that holds it without running it, as a step's name: or a
    run: that only echoes it, counts too, and so does a step that never runs, as one whose if: is
    false. A step that runs the script written another way, as & ./scripts/tests/<name>.ps1, does
    not count.

    It fails on a script in neither, on a listed exception CI runs anyway or load-check.ps1 no
    longer runs, on an input file that does not exist, and when it finds no such script in
    load-check.ps1 at all, which would mean load-check.ps1 calls them some other way. It runs no
    game.

.PARAMETER LoadCheck
    The load check to read. Defaults to scripts/load-check.ps1.

.PARAMETER Workflow
    The workflow to read. Defaults to .github/workflows/check.yml.

.EXAMPLE
    pwsh -NoProfile -File scripts/tests/ci-steps.ps1
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [string] $LoadCheck = (Join-Path $PSScriptRoot '../load-check.ps1'),
    [string] $Workflow = (Join-Path $PSScriptRoot '../../.github/workflows/check.yml')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# The scripts load-check.ps1 names that CI cannot run, and why. A new one goes here with its
# reason, and docs/agents/checks.md's intro says so. missing-assets.ps1 is named as the harness's
# -Check, so it runs on the loaded game, not before it; it is read as the others are (#73).
$except = @{
    'harness-lib.ps1'    = "reads a game install's data folder"
    'missing-assets.ps1' = 'runs on the loaded game, as the harness''s -Check'
}

foreach ($file in $LoadCheck, $Workflow) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { Write-Host "ci-steps: CHECK FAILED: no file $file"; exit 1 }
}

$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path -LiteralPath $LoadCheck).Path, [ref] $tokens, [ref] $errors)
if ($errors) { Write-Host "ci-steps: CHECK FAILED: $LoadCheck does not parse: $($errors[0].Message)"; exit 1 }
$strings = $ast.FindAll({
        param($n)
        $n -is [System.Management.Automation.Language.StringConstantExpressionAst] -or
        $n -is [System.Management.Automation.Language.ExpandableStringExpressionAst]
    }, $true)
$run = @($strings | ForEach-Object { [regex]::Matches($_.Value, '(?<![\w.-])tests[/\\]([\w.-]+\.ps1)') } |
        ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)

$inCi = @(Get-Content -LiteralPath $Workflow | ForEach-Object { $_ -replace '(^|\s)#.*$', '' } |
        ForEach-Object { [regex]::Matches($_, '(?i)-File\s+(?:\./)?scripts/tests/([\w.-]+\.ps1)') | ForEach-Object { $_.Groups[1].Value } } |
        Sort-Object -Unique)

$broken = @(
    if (-not $run.Count) { "no tests/<name>.ps1 found in $LoadCheck" }
    foreach ($t in $run) {
        if ($t -notin $inCi -and -not $except.ContainsKey($t)) { "$t runs in load-check.ps1 and no line of check.yml holds -File scripts/tests/$t" }
    }
    foreach ($t in $except.Keys) {
        if ($t -in $inCi) { "$t is listed as one CI cannot run ($($except[$t])), but check.yml runs it" }
        if ($t -notin $run) { "$t is listed as one CI cannot run, but load-check.ps1 no longer runs it" }
    }
)
if ($broken.Count) {
    Write-Host "ci-steps: CHECK FAILED: the scripts load-check.ps1 names and check.yml's steps disagree"
    $broken | ForEach-Object { Write-Host "  $_" }
    exit 1
}
$ran = @($run | Where-Object { $_ -in $inCi })
$listed = if ($except.Count) { "; the rest are listed: $(($except.Keys | Sort-Object) -join ', ')" } else { '' }
Write-Host "ci-steps: CHECK PASSED: check.yml runs $($ran.Count) of the $($run.Count) scripts load-check.ps1 names$listed"
exit 0
