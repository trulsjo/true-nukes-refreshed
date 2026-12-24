<#
.SYNOPSIS
    Checks how scripts/load-check.ps1 and scripts/port-probe.ps1 read -With: each form of a list
    turns on the mods it names and what they require, and a name that is no bundled mod is refused
    (#190). Starts no game.

.DESCRIPTION
    Each script runs in a pwsh of its own against an install made for the test: a data folder with
    quality, which requires recycler, and elevated-rails, and an empty file as factorio.exe. A
    script given a good list prints the mods it turned on, and then fails, as that file is no
    program; so the printed line is what is checked, not the exit code. A script given a wrong
    name must exit non-zero, name it, list the bundled mods, and print no such line.

    Under -File the forms are one name; a list in quotes, with and without a space after its comma;
    an empty string, which turns on nothing; and a misspelt name, alone and after a good one. Under
    -Command they are a list in quotes with a space after its comma, and a list without quotes,
    which PowerShell passes as an array.

.EXAMPLE
    pwsh -NoProfile -File scripts/tests/bundled-with.ps1
#>

#Requires -Version 7.2
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scripts = Resolve-Path (Join-Path $PSScriptRoot '..')
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('tnw-test-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$exe = Join-Path $scratch 'bin/x64/factorio.exe'
$tmp = Join-Path $scratch 'tmp'

$both = 'elevated-rails, quality, recycler'
$forms = @(
    @{ Name = '-File, one name'; Kind = 'File'; With = 'quality'; On = 'quality, recycler' }
    @{ Name = '-File, a quoted list'; Kind = 'File'; With = 'quality,elevated-rails'; On = $both }
    @{ Name = '-File, a quoted list with a space'; Kind = 'File'; With = 'quality, elevated-rails'; On = $both }
    @{ Name = '-Command, a quoted list with a space'; Kind = 'Command'; With = "'quality, elevated-rails'"; On = $both }
    @{ Name = '-Command, an array'; Kind = 'Command'; With = 'quality,elevated-rails'; On = $both }
    @{ Name = '-File, an empty string'; Kind = 'File'; With = ''; On = '' }
    @{ Name = '-File, a misspelt name'; Kind = 'File'; With = 'qualty'; Wrong = 'qualty' }
    @{ Name = '-File, a good and a misspelt name'; Kind = 'File'; With = 'quality,qualty'; Wrong = 'qualty' }
)
$runs = @(foreach ($script in 'load-check.ps1', 'port-probe.ps1') {
        foreach ($form in $forms) { @{ Script = $script; Form = $form } }
    })

$saved = $env:TMP, $env:TEMP, $env:FACTORIO_EXE
$failed = 0
$checked = 0
function Check([bool] $Ok, [string] $What) {
    $script:checked++
    if ($Ok) { Write-Host "ok: $What" } else { Write-Host "FAILED: $What"; $script:failed++ }
}

try {
    New-Item -ItemType Directory $tmp, (Split-Path $exe) | Out-Null
    New-Item -ItemType File $exe | Out-Null
    $required = @{ 'base' = @(); 'recycler' = @('base'); 'quality' = @('base', 'recycler'); 'elevated-rails' = @('base') }
    foreach ($name in $required.Keys) {
        $folder = New-Item -ItemType Directory (Join-Path $scratch "data/$name")
        @{ name = $name; version = '2.1.24'; dependencies = $required[$name] } | ConvertTo-Json |
            Set-Content (Join-Path $folder 'info.json')
    }
    $env:TMP = $env:TEMP = $tmp
    $env:FACTORIO_EXE = $exe

    $results = @($runs | ForEach-Object -ThrottleLimit 6 -Parallel {
        $path = Join-Path $using:scripts $_.Script
        $form = $_.Form
        $probe = @(if ($_.Script -eq 'port-probe.ps1') { '-Probe', 'basic' })
        $out = if ($form.Kind -eq 'File') { pwsh -NoProfile -File $path @probe -With $form.With 2>&1 }
        else { pwsh -NoProfile -Command "& '$path' $probe -With $($form.With)" 2>&1 }
        @{ Script = $_.Script; Form = $form; Code = $LASTEXITCODE; Out = ($out | Out-String -Width 4096) }
        })

    foreach ($r in $results) {
        $label = "$($r.Script), $($r.Form.Name)"
        # What the script says it turned on: '' where it says none, and $null where the harness
        # was not built, which port-probe.ps1 shows by its harness: line.
        $on = if ($r.Script -eq 'load-check.ps1') {
            if ($r.Out -match 'bundled enabled: ([^\r\n]*)') { $Matches[1].Trim() -replace '^none \(base only\)$', '' }
        }
        elseif ($r.Out -match '(?m)^with: ([^\r\n]*)') { $Matches[1].Trim() }
        elseif ($r.Out -match '(?m)^harness: ') { '' }

        if ($r.Form.ContainsKey('Wrong')) {
            Check ($null -eq $on -and $r.Code -ne 0) "${label}: refused before a harness is built (exit $($r.Code))"
            $said = $r.Out -replace '\s+', ' '
            Check ($said.Contains("names no bundled mod: $($r.Form.Wrong).") -and $said.Contains("Available: $both.")) "${label}: names $($r.Form.Wrong) alone, and the bundled mods"
        }
        else {
            Check ($on -ceq $r.Form.On) "${label}: turns on '$($r.Form.On)'$(if ($on -cne $r.Form.On) { ", not '$on'" })"
        }
    }
}
finally {
    $env:TMP, $env:TEMP, $env:FACTORIO_EXE = $saved
    # A run that failed to remove its harness leaves junctions to the mods' source folders here, and
    # a recursive delete would follow them, so each junction is unlinked first.
    Get-ChildItem -LiteralPath $tmp -Recurse -Depth 2 -Force -ErrorAction SilentlyContinue |
        Where-Object LinkType -eq 'Junction' | ForEach-Object { [IO.Directory]::Delete($_.FullName) }
    Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "$checked checks, $failed failed"
exit [int] [bool] $failed
