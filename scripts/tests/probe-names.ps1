<#
.SYNOPSIS
    Checks that scripts/port-probe.ps1 refuses a -Probe that is not, in exact case, a probe the
    probe mod defines, before it builds anything (#145). Starts no game.

.DESCRIPTION
    Three kinds of case:
      order   the runner, read by the parser: it calls Assert-ProbeName -Name $Probe as a
              top-level statement before its try, which makes the probe-mod copy and the
              harness. Only a read can show this, as that try's finally removes both again.
      check   Assert-ProbeName, taken from the runner by the parser and run alone: every probe
              scripts/port-probe/control.lua defines passes, both those docs/agents/checks.md
              lists and each name this test's own read of the file finds; Achieve, Basic,
              nosuchprobe and BIG1M are refused, each with a message naming it and listing exactly
              the probes that read found, compared ordinally, while big1M passes; basic with a soft
              hyphen in it, which a culture comparison would take for basic, is refused; a missing
              control.lua refuses basic, and one that defines no probe refuses it, saying it found
              none; a name defined only on a line commented out with -- is refused, as the
              runner's help says.
      runner  the runner itself, with Achieve, Basic, nosuchprobe and basic with a soft hyphen in
              it, its output read as UTF-8: it exits non-zero, says it found no such probe, prints
              the refusal on a line of its own, which the error view would wrap, listing exactly
              the probes as the check cases do, and leaves no tnp-* or load-harness-* folder. TMP
              and TEMP point at a scratch folder of the test's own, and FACTORIO_EXE at a file that
              does not exist, so no game can start even where the check is gone. A folder made and
              removed again before the refusal is not seen; that is what the order case is for.

    The names this test reads itself are every probes.<name> = in control.lua, wherever on a line,
    so a probe the runner's read missed would fail here.

.EXAMPLE
    pwsh -NoProfile -File scripts/tests/probe-names.ps1
#>

#Requires -Version 7.2
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$runner = (Resolve-Path (Join-Path $PSScriptRoot '../port-probe.ps1')).Path
$control = (Resolve-Path (Join-Path $PSScriptRoot '../port-probe/control.lua')).Path

$failed = 0
$checked = 0
function Check([bool] $Ok, [string] $What) {
    $script:checked++
    if ($Ok) { Write-Host "ok: $What" } else { Write-Host "FAILED: $What"; $script:failed++ }
}

# The check as the runner defines it, run here alone.
$tokens = $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($runner, [ref] $tokens, [ref] $errors)
$definition = $ast.Find({
        param($node)
        $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Assert-ProbeName'
    }, $true)
Check ([bool] $definition) 'port-probe.ps1 defines Assert-ProbeName'

# Where the runner calls the check: a statement of its own at the top level, before the try that
# makes the probe-mod copy and the harness. A run cannot show this, since the try's finally removes
# both again, whether or not they were made.
$top = @($ast.EndBlock.Statements)
$call = @(0..($top.Count - 1) | Where-Object {
        $top[$_] -is [System.Management.Automation.Language.PipelineAst] -and
        $top[$_].PipelineElements[0] -is [System.Management.Automation.Language.CommandAst] -and
        $top[$_].PipelineElements[0].GetCommandName() -eq 'Assert-ProbeName'
    })
$try = @(0..($top.Count - 1) | Where-Object { $top[$_] -is [System.Management.Automation.Language.TryStatementAst] })
Check ($call.Count -and $try.Count -and $call[0] -lt $try[0]) 'port-probe.ps1 calls Assert-ProbeName at the top level, before its try'
# Given -Name $Probe itself, so a call that checks some other name cannot stand in for it.
$bound = if ($call.Count) {
    [System.Management.Automation.Language.StaticParameterBinder]::BindCommand($top[$call[0]].PipelineElements[0]).BoundParameters['Name']
}
$given = if ($bound) { $bound.Value }
$ok = $given -is [System.Management.Automation.Language.VariableExpressionAst] -and $given.VariablePath.UserPath -eq 'Probe'
Check $ok "that call is given -Name `$Probe$(if (-not $ok) { ", not $(if ($given) { $given } else { 'any -Name' })" })"

# The message Assert-ProbeName throws for $Name, or '' where it passes it.
function Get-Refusal([string] $Name, [string] $ControlFile = $control) {
    try { Assert-ProbeName -Name $Name -ControlFile $ControlFile 6>$null; '' }
    catch { "$_" }
}

# Where the list a refusal gives after "the probes are " and the names this test read from
# control.lua ($read) differ, each name marked, or nothing where they agree. Compared ordinally, as
# probes[arg] compares: Compare-Object compares by culture, which ignores a soft hyphen. The sets
# hold a name once, so a name the list gives more than once is reported apart.
function Get-ListDifference([string] $Refusal) {
    $named = @(if ($Refusal -match '; the probes are (.+)$') { $Matches[1] -split ', ' })
    if (-not $named.Count) { return 'no list of probes' }
    $isRead = [Collections.Generic.HashSet[string]]::new([string[]] $read, [StringComparer]::Ordinal)
    $isNamed = [Collections.Generic.HashSet[string]]::new([string[]] $named, [StringComparer]::Ordinal)
    $named | Where-Object { -not $isRead.Contains($_) } | ForEach-Object { "$_ (not a probe)" }
    $read | Where-Object { -not $isNamed.Contains($_) } | ForEach-Object { "$_ (left out)" }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $repeated = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $named | Where-Object { -not $seen.Add($_) -and $repeated.Add($_) } |
        ForEach-Object { "$_ (listed more than once)" }
}

# The test's own folder, removed however the test ends: fixtures/ holds the control.lua files made
# for the check cases, and tmp/ is TMP and TEMP for the runner cases.
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('tnn-test-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$fixtures = Join-Path $scratch 'fixtures'
$tmp = Join-Path $scratch 'tmp'
$saved = $env:TMP, $env:TEMP, $env:FACTORIO_EXE
$savedEncoding = [Console]::OutputEncoding
# A character a culture comparison ignores: probes[arg] compares bytes, so it must not pass.
$softHyphen = 'ba' + [char] 0x00AD + 'sic'
try {
    New-Item -ItemType Directory $fixtures, $tmp | Out-Null

    # The probes docs/agents/checks.md lists under port-probe.ps1, as it spells them.
    $listed = @('testsite', 'testsite15', 'fusionsite', 'shotgunclear', 'shellslots', 'big15', 'big2s15',
        'big100', 'big1M', 'blastdamage', 'basic', 'fixture', 'fixturesite', 'californium', 'craters', 'landfill',
        'productivity', 'testcount', 'qualitysite', 'qualitydamage', 'centrifugequality', 'sitecountdown', 'siterecycle', 'fireshield', 'blasttargets', 'blastsurface', 'fusionsmall', 'globals', 'savedglobals', 'achieve',
        'achievecheat', 'everything', 'crateredges', 'testgui', 'factoriopedia', 'multiforcea', 'multiforceb', 'multiforcec')
    $read = @([regex]::Matches((Get-Content -LiteralPath $control -Raw), 'probes\.(\w+)\s*=') |
        ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique -CaseSensitive)
    Check ($read.Count -ge $listed.Count) "this test's read of control.lua finds $($read.Count) probes, at least the $($listed.Count) docs/agents/checks.md lists"

    if ($definition) {
        . ([scriptblock]::Create($definition.Extent.Text))

        foreach ($name in @($listed) + @($read | Where-Object { $_ -cnotin $listed })) {
            $refusal = Get-Refusal $name
            Check (-not $refusal) "check: $name passes$(if ($refusal) { ", but: $refusal" })"
        }

        foreach ($name in 'Achieve', 'Basic', 'nosuchprobe', 'BIG1M') {
            $refusal = Get-Refusal $name
            Check ($refusal -and $refusal.Contains("'$name'")) "check: $name is refused, naming it$(if ($refusal) { ": $refusal" })"
            $differ = @(Get-ListDifference $refusal)
            Check (-not $differ.Count) "check: $name's refusal names every probe as control.lua spells it, and no other$(if ($differ.Count) { ": $($differ -join ', ')" })"
        }

        Check ([bool] (Get-Refusal $softHyphen)) 'check: basic with a soft hyphen (U+00AD) in it is refused'

        $empty = Join-Path $fixtures 'control.lua'
        Set-Content -LiteralPath $empty "local probes = {}`nlocal probe = arg and probes[arg]"
        $refusal = Get-Refusal 'basic' $empty
        Check ($refusal.Contains('found no probe')) "check: a control.lua that defines no probe refuses basic, saying it found none$(if ($refusal) { ": $refusal" })"
        Check ([bool] (Get-Refusal 'basic' (Join-Path $fixtures 'missing.lua'))) 'check: a missing control.lua refuses basic'

        # The convention the runner's help states: a probe commented out with -- is not one.
        $commented = Join-Path $fixtures 'commented.lua'
        Set-Content -LiteralPath $commented "local probes = {}`nprobes.basic = function() end`n-- probes.ghost = function() end"
        Check (-not (Get-Refusal 'basic' $commented)) 'check: beside a commented-out probe, basic passes'
        Check ([bool] (Get-Refusal 'ghost' $commented)) 'check: ghost, defined only on a line commented out with --, is refused'
    }

    # The runner itself. The child pwsh inherits TMP, TEMP and FACTORIO_EXE from this process, and
    # its output is read as UTF-8, which the console's code page, as IBM437, would garble.
    $env:TMP = $env:TEMP = $tmp
    $env:FACTORIO_EXE = Join-Path $scratch 'no-factorio.exe'
    [Console]::OutputEncoding = [Text.Encoding]::UTF8
    foreach ($name in 'Achieve', 'Basic', 'nosuchprobe', $softHyphen) {
        $label = $name.Replace([string] [char] 0x00AD, '<U+00AD>')
        $out = (& pwsh -NoProfile -File $runner -Probe $name 2>&1 | Out-String)
        $code = $LASTEXITCODE
        Check ($code -ne 0) "runner: -Probe $label exits non-zero ($code)"
        Check ($out.Contains("no probe named '$name'")) "runner: -Probe $label says no probe is named so"
        # The refusal as the runner prints it on a line of its own, since the error view wraps it.
        $line = @($out -split '\r?\n' | Where-Object { $_.StartsWith("no probe named '$name'", [StringComparison]::Ordinal) })
        $differ = @(if ($line.Count) { Get-ListDifference $line[0] } else { 'no line of its own' })
        Check (-not $differ.Count) "runner: -Probe $label's refusal names every probe as control.lua spells it, and no other$(if ($differ.Count) { ": $($differ -join ', ')" })"
        $left = @(Get-ChildItem -LiteralPath $tmp -Force | ForEach-Object Name)
        Check (-not $left.Count) "runner: -Probe $label leaves nothing in TMP$(if ($left.Count) { ": $($left -join ', ')" })"
    }
}
finally {
    $env:TMP, $env:TEMP, $env:FACTORIO_EXE = $saved
    [Console]::OutputEncoding = $savedEncoding
    Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "$checked checks, $failed failed"
exit [int] [bool] $failed
