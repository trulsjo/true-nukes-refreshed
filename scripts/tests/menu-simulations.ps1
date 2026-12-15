<#
.SYNOPSIS
    A -Check for load-check.ps1: the three menu simulations are registered as ported (#31).

.DESCRIPTION
    With enable-menu-backgrounds at its default, on, the dump's main_menu_simulations hold
    nuke_1x20t, nuke_many_2t and nuke_1x1kt. Each sets mods to true-nukes-refreshed and
    warheads-refreshed, so the menu simulation runs the mod's own control.lua, and its init has no
    1.1 call (game.camera_position, game.camera_zoom, evolution_factor =). Nor has it
    script.on_event, which stands in for the 2021 runtime copy that registered its events so. The
    20 t and 2 t inits each fire a projectile, and each name an init gives create_entity is a
    projectile in the dump.

    Then it builds a second harness of the same mods and menu-simulations-off, a stub whose
    settings-final-fixes sets the setting's default to false and whose data.lua keeps the value the
    data stage reads in a mod-data prototype. It requires that dump to show false there and to
    hold none of the three. It cannot see how a menu simulation plays: that
    needs the game's main menu.

.EXAMPLE
    pwsh -File scripts/load-check.ps1 -Check scripts/tests/menu-simulations.ps1
#>
param([Parameter(Mandatory)] [object] $Harness, [Parameter(Mandatory)] [object] $Load)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$lib = Join-Path $PSScriptRoot '../../vendor/grado-factorio-tools/scripts/load-harness-lib.ps1'
. $lib

$failed = 0
function Test-That([bool] $Ok, [string] $What) {
    if ($Ok) { Write-Host "ok: $What" } else { Write-Host "FAILED: $What"; $script:failed++ }
}
function Read-Dump([string] $Path) { Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -AsHashtable }
function Get-MenuSimulations([hashtable] $Dump) {
    $Dump['utility-constants']['default']['main_menu_simulations']
}

$names = @('nuke_1x20t', 'nuke_many_2t', 'nuke_1x1kt')
$on = Read-Dump (Invoke-HarnessDump -Harness $Harness -Tag 'menusim-on')
$onSims = Get-MenuSimulations $on
foreach ($name in $names) {
    Test-That $onSims.ContainsKey($name) "setting on: $name is registered"
    if (-not $onSims.ContainsKey($name)) { continue }
    $sim = $onSims[$name]
    $mods = if ($sim.ContainsKey('mods')) { @($sim['mods']) } else { @() }
    $got = ($mods | Sort-Object) -join ', '
    Test-That ($got -eq 'true-nukes-refreshed, warheads-refreshed') "$name sets mods to the two mods ($got)"
    $init = [string] $sim['init']
    foreach ($old in 'game.camera_position', 'game.camera_zoom', 'evolution_factor =',
        'script.on_event') {
        Test-That (-not $init.Contains($old)) "$name's init has no '$old'"
    }
    $fired = @([regex]::Matches($init, 'create_entity\s*\{\s*name\s*=\s*"([^"]+)"') |
            ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
    # The 1 kt menu simulation's blast comes from its save; the other two fire their own.
    if ($name -ne 'nuke_1x1kt') { Test-That ($fired.Count -gt 0) "$name's init fires a projectile" }
    foreach ($p in $fired) {
        Test-That $on['projectile'].ContainsKey($p) "$name fires '$p', a projectile in the dump"
    }
}

$stub = Join-Path $PSScriptRoot 'menu-simulations-off'
$off = New-LoadHarness -Mods (@($Harness.Mods | ForEach-Object Path) + $stub) -FactorioExe $Harness.FactorioExe
try {
    $offDump = Read-Dump (Invoke-HarnessDump -Harness $off -Tag 'menusim-off')
    $value = $offDump['mod-data']['menu-simulations-off']['data']['enable-menu-backgrounds']
    Test-That ($value -eq $false) "setting off: the data stage read enable-menu-backgrounds as false ($value)"
    $offSims = Get-MenuSimulations $offDump
    foreach ($name in $names) {
        Test-That (-not $offSims.ContainsKey($name)) "setting off: $name is not registered"
    }
}
finally { Remove-LoadHarness -Harness $off }

if ($failed) { Write-Host "CHECK FAILED: $failed expectation(s) unmet"; exit 1 }
Write-Host "CHECK PASSED: the three menu simulations are registered as ported, and only with the setting on"
exit 0
