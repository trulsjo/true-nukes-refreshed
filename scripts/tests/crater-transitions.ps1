<#
.SYNOPSIS
    A -Check for load-check.ps1: the crater tiles draw their own edges, as 1.1 had them (#113).

.DESCRIPTION
    nuclear-shallow, nuclear-crater and nuclear-high each carry one transition drawn from base's
    water-transitions/nuclear-ground.png, whose to_tiles are 1.1's list: shallow and crater with
    the seven water tiles as well, high with the crater tiles and the tiles before it.
    nuclear-deep carries none, and no tile keeps the transition key 2.x does not read.

.EXAMPLE
    pwsh -File scripts/load-check.ps1 -Check scripts/tests/crater-transitions.ps1
#>
param([Parameter(Mandatory)] [object] $Harness, [Parameter(Mandatory)] [object] $Load)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$lib = Join-Path $PSScriptRoot '../../vendor/grado-factorio-tools/scripts/load-harness-lib.ps1'
. $lib

$tiles = (Get-Content -LiteralPath (Invoke-HarnessDump -Harness $Harness -Tag 'transitions') -Raw |
    ConvertFrom-Json -AsHashtable)['tile']
$failed = 0
function Test-That([bool] $Ok, [string] $What) {
    if ($Ok) { Write-Host "ok: $What" } else { Write-Host "FAILED: $What"; $script:failed++ }
}
$sheet = '__base__/graphics/terrain/water-transitions/nuclear-ground.png'
$water = @('water', 'deepwater', 'water-green', 'deepwater-green', 'water-shallow', 'water-mud',
    'water-wube')
$crater = @('nuclear-deep', 'nuclear-crater', 'nuclear-deep-fill', 'nuclear-deep-shallow-fill',
    'nuclear-crater-shallow-fill')
$want = @{
    'nuclear-shallow' = $crater + $water
    'nuclear-crater'  = @('nuclear-deep', 'nuclear-deep-shallow-fill') + $water
}
foreach ($name in 'nuclear-shallow', 'nuclear-crater', 'nuclear-high') {
    $tile = $tiles[$name]
    Test-That (-not $tile.ContainsKey('transition')) "$name has no 'transition' key"
    $list = if ($tile.ContainsKey('transitions')) { @($tile['transitions']) } else { @() }
    $fromSheet = @($list | Where-Object {
            $_ -is [System.Collections.IDictionary] -and $_['spritesheet'] -eq $sheet })
    Test-That ($fromSheet.Count -eq 1) "$name has one transition from nuclear-ground.png ($($fromSheet.Count))"
    if ($fromSheet.Count -ne 1) { continue }
    $to = @($fromSheet[0]['to_tiles'])
    Write-Host "  $name to_tiles: $($to.Count) tile(s)"
    if ($want.ContainsKey($name)) {
        $differ = @(Compare-Object $want[$name] $to)
        Test-That ($differ.Count -eq 0) "$name to_tiles are 1.1's and the water tiles"
    } else {
        $sample = $crater + 'nuclear-shallow', 'water', 'grass-1'
        $missing = @($sample | Where-Object { $_ -notin $to })
        Test-That ($missing.Count -eq 0) "$name to_tiles hold the crater tiles, water and grass-1 (missing: $($missing -join ', '))"
    }
}
Test-That (-not $tiles['nuclear-deep'].ContainsKey('transitions')) 'nuclear-deep has no transitions'
if ($failed) { Write-Host "CHECK FAILED: $failed expectation(s) unmet"; exit 1 }
Write-Host "CHECK PASSED: the crater tiles carry 1.1's transitions"
exit 0
