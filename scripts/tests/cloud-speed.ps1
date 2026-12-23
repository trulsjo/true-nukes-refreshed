<#
.SYNOPSIS
    A -Check for load-check.ps1: each big mushroom cloud plays at the same speed with the graphics
    mod on as off (#161).

.DESCRIPTION
    Dumps the prototypes twice, with true-nukes-graphics-refreshed enabled and disabled. Each of the
    twelve big-, huge- and really-huge-uranium-explosion-* has to be in both dumps with an
    animation_speed, and the same one: the main mod and the graphics mod each set their own, and a
    missing one loads as the game's default of 1. It does not compare the twelve with each other,
    and it reads no picture, so it does not see how a cloud looks.

.EXAMPLE
    pwsh -File scripts/load-check.ps1 -Check scripts/tests/cloud-speed.ps1
#>
param([Parameter(Mandatory)] [object] $Harness, [Parameter(Mandatory)] [object] $Load)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$lib = Join-Path $PSScriptRoot '../../vendor/grado-factorio-tools/scripts/load-harness-lib.ps1'
. $lib

function Get-Explosion([string] $Tag, [string[]] $Disabled = @()) {
    $dump = Invoke-HarnessDump -Harness $Harness -Tag $Tag -Disabled $Disabled
    (Get-Content -LiteralPath $dump -Raw | ConvertFrom-Json -AsHashtable)['explosion']
}

function Get-CloudSpeed([hashtable] $Explosions, [string] $Name) {
    if (-not $Explosions.ContainsKey($Name)) { return 'no such explosion' }
    $Explosions[$Name]['animations'][0]['animation_speed'] ?? 'missing'
}

$on = Get-Explosion -Tag 'clouds-on'
$off = Get-Explosion -Tag 'clouds-off' -Disabled 'true-nukes-graphics-refreshed'
$failed = 0
foreach ($size in 'big', 'huge', 'really-huge') {
    foreach ($quarter in 'LUQ', 'RUQ', 'LLQ', 'RLQ') {
        $name = "$size-uranium-explosion-$quarter"
        $speedOn = Get-CloudSpeed $on $name
        $speedOff = Get-CloudSpeed $off $name
        $ok = $speedOn -isnot [string] -and $speedOff -isnot [string] -and $speedOn -eq $speedOff
        if (-not $ok) { $failed++ }
        Write-Host "$(if ($ok) { 'ok' } else { 'FAILED' }): $name animation_speed, graphics mod on $speedOn, off $speedOff"
    }
}
if ($failed) { Write-Host "CHECK FAILED: $failed of 12 clouds do not have the same speed with the graphics mod on as off"; exit 1 }
Write-Host 'CHECK PASSED: each of the 12 clouds has the same speed with the graphics mod on as off'
exit 0
