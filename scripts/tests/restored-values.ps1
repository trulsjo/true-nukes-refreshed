<#
.SYNOPSIS
    A -Check for load-check.ps1: the values restored from True Nukes 1.1 hold in the data dump.

.DESCRIPTION
    The dump is the final data, after every mod's data stages, so a later stage that changed
    these values again would show here.

    thermobaric-wave-fire: damage_per_tick 13 / 60 fire, initial_lifetime 5 (#117).

.EXAMPLE
    pwsh -NoProfile -File scripts/load-check.ps1 -Check scripts/tests/restored-values.ps1
#>
param([Parameter(Mandatory)] [object] $Harness, [Parameter(Mandatory)] [object] $Load)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$lib = Join-Path $PSScriptRoot '../../vendor/grado-factorio-tools/scripts/load-harness-lib.ps1'
. $lib

$dump = Get-Content -LiteralPath (Invoke-HarnessDump -Harness $Harness -Tag 'restored') -Raw |
    ConvertFrom-Json -AsHashtable
$failures = [System.Collections.Generic.List[string]]::new()

function Test-Near([double] $Actual, [double] $Expected) { [math]::Abs($Actual - $Expected) -lt 1e-6 }

$fire = $dump.fire['thermobaric-wave-fire']
if (-not $fire) {
    $failures.Add('no fire thermobaric-wave-fire in the dump')
} else {
    $damage = $fire.damage_per_tick
    if ($damage.type -ne 'fire' -or -not (Test-Near $damage.amount (13 / 60))) {
        $failures.Add("thermobaric-wave-fire damage_per_tick is $($damage.amount) $($damage.type)," +
            ' not 13 / 60 fire')
    }
    if ($fire.initial_lifetime -ne 5) {
        $failures.Add("thermobaric-wave-fire initial_lifetime is $($fire.initial_lifetime), not 5")
    }
}

if ($failures.Count) {
    $failures | ForEach-Object { Write-Host "CHECK FAILED: $_" }
    exit 1
}
Write-Host 'CHECK PASSED: the restored 1.1 values hold in the dump'
exit 0
