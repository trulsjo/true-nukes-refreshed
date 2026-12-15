<#
.SYNOPSIS
    A -Check for load-check.ps1: the crater tiles draw their own edges, as 1.1 had them (#113).

.DESCRIPTION
    nuclear-shallow, nuclear-crater and nuclear-high each carry one transition drawn from base's
    water-transitions/nuclear-ground.png, whose to_tiles are 1.1's list: shallow and crater with
    the seven water tiles as well, high with every other tile in the dump, each once.
    nuclear-deep carries none, and none of the four keeps the transition key 2.x does not read.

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
foreach ($name in 'nuclear-shallow', 'nuclear-crater', 'nuclear-deep', 'nuclear-high') {
    Test-That (-not $tiles[$name].ContainsKey('transition')) "$name has no 'transition' key"
}
foreach ($name in 'nuclear-shallow', 'nuclear-crater', 'nuclear-high') {
    $tile = $tiles[$name]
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
        # Every tile but nuclear-high itself, each once: 1.1 listed the crater tiles and every
        # tile defined before nuclear-high, which this mod defines last.
        $every = @($tiles.Keys | Where-Object { $_ -ne 'nuclear-high' })
        $missing = @($every | Where-Object { $_ -notin $to })
        $extra = @($to | Where-Object { $_ -notin $every })
        $unique = @($to | Sort-Object -Unique)
        Test-That ($missing.Count -eq 0) "$name to_tiles hold every other tile (missing: $($missing -join ', '))"
        Test-That ($extra.Count -eq 0) "$name to_tiles hold no other name, itself included (extra: $($extra -join ', '))"
        Test-That ($unique.Count -eq $to.Count -and $to.Count -eq $every.Count) "$name to_tiles count $($to.Count), each once, of $($every.Count) other tiles"
    }
}
$deep = @(if ($tiles['nuclear-deep'].ContainsKey('transitions')) { $tiles['nuclear-deep']['transitions'] })
Test-That ($deep.Count -eq 0) "nuclear-deep has no transitions ($($deep.Count))"
if ($failed) { Write-Host "CHECK FAILED: $failed expectation(s) unmet"; exit 1 }
Write-Host "CHECK PASSED: the crater tiles carry 1.1's transitions"
exit 0
