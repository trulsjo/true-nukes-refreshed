<#
.SYNOPSIS
    A -Check for load-check.ps1: the three menu simulations are registered as ported (#31).

.DESCRIPTION
    With enable-menu-backgrounds at its default, on, the dump's main_menu_simulations hold
    nuke_1x20t, nuke_many_2t and nuke_1x1kt. Each sets mods to true-nukes-refreshed and
    warheads-refreshed, so the menu simulation runs the mod's own control.lua. Its init, read with
    its block comments and line-start comments taken out, has no `--` after code and no 1.1 call
    (game.camera_position, game.camera_zoom, evolution_factor =), nor script.on_event, which stands
    in for the 2021 runtime copy that registered its events so. It calls create_entity as many times
    as 1.1's had shots, 20 t once, 2 t twice and 1 kt never, and each name it gives is a projectile
    in the dump whose entry carries the mod's script trigger of that yield, Atomic Weapon hit 20t or
    2t.

    Then, for each startup setting a gate in data.lua reads (enable-menu-backgrounds,
    enable-compact-medium-atomics, enable-medium-atomics, Warheads' enable-big-rocket and
    enable-cannon-shell, and enable-large-atomics), it builds a harness of the same mods and a stub,
    menu-simulations-off, written to a temp folder from its info.json, whose settings-final-fixes
    sets that setting's default to false and whose data.lua keeps the value the data stage reads in
    a mod-data prototype. It requires that value false, exactly the menu simulations the other
    settings allow registered, and each projectile those fire a projectile in that dump. It turns
    one setting off at a time, never two. It cannot see how a menu simulation plays: that needs the
    game's main menu.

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
# An init's Lua with its block comments and the line comments that start a line taken out, so a
# call commented out is not read. A "--" after code stays, since it may sit inside a string.
function Remove-LuaComment([string] $Init) {
    ($Init -replace '--\[(=*)\[[\s\S]*?\]\1\]', '') -replace '(?m)^[ \t]*--[^\r\n]*', ''
}
# Each name an init's code gives create_entity, once per call.
function Get-Fired([string] $Init) {
    @([regex]::Matches((Remove-LuaComment $Init), 'create_entity\s*\{\s*name\s*=\s*"([^"]+)"') |
            ForEach-Object { $_.Groups[1].Value })
}

# Every effect_id anywhere under a prototype's dump entry.
function Get-EffectId([object] $Node) {
    if ($Node -is [System.Collections.IDictionary]) {
        foreach ($key in $Node.Keys) {
            if ($key -eq 'effect_id') { $Node[$key] } else { Get-EffectId $Node[$key] }
        }
    }
    elseif ($Node -is [System.Collections.IList]) { foreach ($item in $Node) { Get-EffectId $item } }
}

$names = @('nuke_1x20t', 'nuke_many_2t', 'nuke_1x1kt')
# The mod's own script trigger each fired projectile must carry, so base's atomic-rocket fails.
$trigger = @{ 'nuke_1x20t' = 'Atomic Weapon hit 20t'; 'nuke_many_2t' = 'Atomic Weapon hit 2t' }
# The 1 kt menu simulation's blast comes from its save; the 20 t fires one, the 2 t two.
$shots = @{ 'nuke_1x20t' = 1; 'nuke_many_2t' = 2; 'nuke_1x1kt' = 0 }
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
    $code = Remove-LuaComment $init
    foreach ($old in 'game.camera_position', 'game.camera_zoom', 'evolution_factor =',
        'script.on_event') {
        Test-That (-not $code.Contains($old)) "$name's init code has no '$old'"
    }
    # A "--" after code may open a comment or sit in a string; the check reads neither, so it fails.
    Test-That (-not $code.Contains('--')) "$name's init has no '--' after code"
    $fired = @(Get-Fired $init)
    Test-That ($fired.Count -eq $shots[$name]) "$name's init fires $($shots[$name]) projectile(s) ($($fired.Count))"
    foreach ($p in @($fired | Sort-Object -Unique)) {
        Test-That $on['projectile'].ContainsKey($p) "$name fires '$p', a projectile in the dump"
        if (-not $on['projectile'].ContainsKey($p)) { continue }
        $ids = @(Get-EffectId $on['projectile'][$p] | Sort-Object -Unique)
        Test-That ($trigger[$name] -in $ids) "$name's '$p' carries '$($trigger[$name])' ($($ids -join ', '))"
    }
}

# Each setting a gate reads, turned off alone, and the menu simulations left registered.
$cases = [ordered]@{
    'enable-menu-backgrounds'       = @()
    'enable-compact-medium-atomics' = @('nuke_1x1kt')
    'enable-medium-atomics'         = @('nuke_1x1kt')
    'enable-big-rocket'             = @('nuke_many_2t', 'nuke_1x1kt')
    'enable-cannon-shell'           = @('nuke_1x20t', 'nuke_1x1kt')
    'enable-large-atomics'          = @('nuke_1x20t', 'nuke_many_2t')
}
$stubRoot = Join-Path ([IO.Path]::GetTempPath()) ('menusim-stub-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$stub = Join-Path $stubRoot 'menu-simulations-off'
try {
    New-Item -ItemType Directory -Path $stub -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'menu-simulations-off/info.json') -Destination $stub
    foreach ($setting in $cases.Keys) {
        # The stub sets the one setting's default to false, and keeps the value the data stage
        # reads in a mod-data prototype, as the dump holds no settings.
        "data.raw['bool-setting']['$setting'].default_value = false" |
            Set-Content -LiteralPath (Join-Path $stub 'settings-final-fixes.lua')
        "data:extend({{type = 'mod-data', name = 'menu-simulations-off', data = {value = settings.startup['$setting'].value}}})" |
            Set-Content -LiteralPath (Join-Path $stub 'data.lua')
        $off = New-LoadHarness -Mods (@($Harness.Mods | ForEach-Object Path) + $stub) -FactorioExe $Harness.FactorioExe
        try {
            $offDump = Read-Dump (Invoke-HarnessDump -Harness $off -Tag 'menusim-off')
            $value = $offDump['mod-data']['menu-simulations-off']['data']['value']
            Test-That ($value -eq $false) "$setting off: the data stage read it as false ($value)"
            $offSims = Get-MenuSimulations $offDump
            foreach ($name in $names) {
                $want = $name -in $cases[$setting]
                Test-That ($offSims.ContainsKey($name) -eq $want) "$setting off: $name is $(if ($want) { '' } else { 'not ' })registered"
                if (-not $offSims.ContainsKey($name)) { continue }
                foreach ($p in @(Get-Fired ([string] $offSims[$name]['init']) | Sort-Object -Unique)) {
                    Test-That $offDump['projectile'].ContainsKey($p) "$setting off: $name fires '$p', a projectile in the dump"
                }
            }
        }
        finally { Remove-LoadHarness -Harness $off }
    }
}
finally { Remove-Item -LiteralPath $stubRoot -Recurse -Force -ErrorAction SilentlyContinue }

if ($failed) { Write-Host "CHECK FAILED: $failed expectation(s) unmet"; exit 1 }
Write-Host "CHECK PASSED: the three menu simulations are registered as ported, and only with the setting on"
exit 0
