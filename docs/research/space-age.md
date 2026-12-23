# What happens in the three mods with Space Age enabled

## The answer

([#180](https://github.com/trulsjo/true-nukes-refreshed/issues/180), for the map in
[#170](https://github.com/trulsjo/true-nukes-refreshed/issues/170).)

- **The set loads and a new map starts**, and every technology of ours can still be researched.
- **One breakage: the game stops with an error when a surface goes away while a blast runs on
  it.** A blast that kills a space platform's hub does that by itself. Base's own atomic rocket at
  the hub deletes the platform without an error.
- **Blasts run on every planet and on a platform, but know only Nauvis.** They turn lava, oil
  ocean, ammonia ocean, wetland, platform foundation and empty space into Nauvis crater ground.
  The crater later fills with water, on Vulcanus, on Aquilo and in space too.
- **Space Age's own atomic rocket effects are lost** for `atomic-bomb`: lava on Vulcanus, open
  ammonia ocean on Aquilo, a hole in the platform in space. Only a nuclear reactor's meltdown
  still fires base's `atomic-rocket`.
- **Research moves, it does not break.** `atomic-bomb` now comes before space science, and
  `artillery-atomics` and everything behind it waits for Vulcanus.
- **29 of our items weigh more than a rocket lifts**, both test sites and most large warheads
  among them. `atomic-bomb` can fly, where base's own is made too heavy to.
- **Any demolisher with one segment in the fireball dies at once.** Outside it, none is hurt.

Each finding below is a **breakage**, a **gap** (the code does not know something) or a **design
choice** (it works, and whether it should is open). None is chosen here: the choices are Truls's.

## How it was checked

- **Date:** 2026-12-23, on `main` at `4e2c591`.
- **Game:** the zip install of 2.1.24, headless, with `space-age`, `quality`, `elevated-rails` and
  `recycler` 2.1.24 enabled. Each run had the shared load harness's isolated directories. All the
  mods' settings were at their defaults.
- **Measured** means run in that game with the throwaway probe in the appendix, or read from the
  prototype dump of such a run (`--dump-data`), which is said each time. **Read** gives the source.
  **Inferred** follows from the others and was not run.
- **The blasts:** a 20 t (`warhead-util-projectile-atomic-20t`) and a 15 kt blast on each planet
  and a platform, a 100 kt blast on Vulcanus and Fulgora, and base's `atomic-rocket` everywhere
  for comparison. Each aimed at a shore where the probe found one near the start. Tiles and
  entities were listed before the blast, and 1 s and 15 s after it.
- **Each run has a new map seed**, so a rerun gives other counts of the same kinds.

## Loading

| # | Finding | Kind | Basis |
|---|---|---|---|
| 1 | The set loads, and `--create` makes a map; every `.png` and `.ogg` named is on disk | none | measured |
| 2 | Fixing `keep-atomic-bomb-without-changes` would stop the load | breakage, not live | measured |

**2.** `CLAUDE.md`'s *Left deliberately* keeps that setting tested without `.value`. With `.value`
added in `data-nukes-technology.lua` and `data-nukes-warheads-create.lua` (both in
`true-nukes-refreshed/prototypes/nukes/`), Space Age fails to load:
`__space-age__/base-data-updates.lua:354: attempt to index field 'atomic-bomb' (a nil value)`.
Our `data.lua` runs before Space Age's, which edits the vanilla recipe. So a second reason now
stands behind leaving it. Space Age's edit, 100 uranium-235, never reaches our recipe, because
`warheads-refreshed/prototypes/generate-all.lua` replaces it later, in `data-updates.lua` (the
two dumps hold the same recipe).

## Blasts

### 3. A surface that goes away stops the game (breakage, measured)

A 20 t blast at a platform's hub ended the run one tick later:

```text
Error while running event true-nukes-refreshed::on_tick (ID 0)
LuaRenderObject API call when LuaRenderObject was invalid.
	__true-nukes-refreshed__/MushroomCloudInBuilt/control.lua:126: in function '?'
```

- **The cause:** the hub dies, the platform's surface is deleted, and code that runs each tick
  goes on using it. Three places do, each shown by patching a copy past the one before:
  1. `everyTick` in `true-nukes-refreshed/MushroomCloudInBuilt/control.lua`, whose light effects
     are invalid;
  2. `move_blast` in `true-nukes-refreshed/scripts/blast-system.lua`, whose surface is `nil`;
  3. `atomic_thermal_blast_internal` in `true-nukes-refreshed/scripts/thermal-system.lua`, the
     same.
- **When:** `everyTick` keeps its light effects for 500 ticks, so any way the surface goes within
  about 8 s of a blast does it. Deleting the platform by script 30 ticks after a 20 t blast 45
  tiles from the hub gave the same error. So does a 15 kt blast 45 tiles from the hub, whose
  fireball reaches it.
- **It is not only Space Age.** Any mod that deletes a surface can reach it (inferred). Space Age
  makes it ordinary play.
- **A player can get there without aiming at the hub.** A rocket turret on a platform fires
  `atomic-bomb` at an asteroid by itself (measured, the asteroid given the enemy force). One shot
  destroyed the turret, left 459 crater tiles and took the hub from 5000 health to 2929.
- `water.fastFill` and `water.slowFill` already check that the surface exists (read,
  `true-nukes-refreshed/scripts/water-system.lua`).

### 4. What each part does, by place

All measured, with the 20 t blast unless said. The crater code is
`nukeTileChangesHeightAware` and, from 100 kt, `chunk_loaded`, in
`true-nukes-refreshed/scripts/crater-system.lua`.

| Place | Liquid or floor it does not know | What our blast did | Base's `atomic-rocket` |
|---|---|---|---|
| Vulcanus | `lava`, `lava-hot` | dry crater ground over it; 7285 lava tiles in the 15 kt, 16173 in the 100 kt | `lava-hot` to 8 tiles, `lava` to 12 |
| Gleba | `gleba-deep-lake`, nine `wetland-*` | the same; 802 lake and 9855 wetland tiles in the 15 kt | `nuclear-ground` |
| Fulgora | `oil-ocean-shallow`, `-shallow-2`, `-deep`, `-deep-2` | the same; 30249 tiles in the 15 kt | `nuclear-ground` |
| Aquilo | `ammoniacal-ocean`, `-2`, `brash-ice` | the same; 29238 tiles in the 15 kt | `ammoniacal-ocean` to 8 tiles, `brash-ice` to 12 |
| Platform | `space-platform-foundation`, `empty-space` | crater ground over both | 448 foundation tiles became `empty-space` |

- **Crater over liquids (gap).** `waterDepths` in
  `true-nukes-refreshed/scripts/water-system.lua` names only Nauvis water and our crater tiles.
  Everything else counts as dry land at height 0. So the rim, `nuclear-high`, stands up out of a
  lava lake or an ocean, and most of the crater there becomes solid ground.
- **Fireball boiling (gap).** On Nauvis the fireball boils water beyond the crater. The liquids
  above were left unchanged there.
- **Empty space (gap).** The crater code skips `out-of-map` but not `empty-space`. A 20 t blast at
  a platform's corner turned 281 tiles of empty space into crater ground outside the platform.
- **Water refill (gap).** `slowFill` turns crater tiles into water with no water near, whatever
  the surface. The 81 `nuclear-shallow` tiles of a dry 20 t crater became `water-mud` on Vulcanus,
  Aquilo and a platform. The crater records were aged through our remote interface, so how long
  it takes in play was not measured; the code waits at least 30 rounds of 1207 ticks, 10 minutes.
  `water-mud` holds the fluid `water` (dump), so an offshore pump would give water on Vulcanus
  (inferred). Fulgora and Gleba run the same code (inferred).
- **No refill from the liquid beside it (gap).** None of the liquids above flows into a crater, as
  `waterTypes` does not name them (read).
- **Fire (gap).** The 20 t left 10,586 to 10,842 fires after 15 s on every surface, a platform
  at pressure 0 included; base's rocket left none. A 15 kt left about 12,000. The thermobaric
  warheads burn in space too: 2478 fires from `TN-thermobaric-1`'s blast.
- **Heat and air blast (gap).** They hurt entities the same everywhere. No code of ours reads a
  surface property such as `pressure` or `gravity` (read: no `get_property` in the three mods),
  so the air blast crosses a vacuum.
- **Tree stumps (gap).** Heat and air blast leave `tree-01-stump`, a Nauvis tree's, for any tree
  they kill: 78,920 after the 15 kt on Gleba, 3294 on Vulcanus. Those planets' trees are type
  `tree`.
- **Pollution (design choice).** With `nukes-cause-pollution` on, its default, a blast on Gleba
  adds its pollution as spores: 30,020 for the 20 t and 315,000 for the 15 kt. Vulcanus, Fulgora,
  Aquilo and a platform have no pollutant, and got none. That spores draw pentapods is inferred.
- **Crater edges (gap).** `nuclear-high`'s transitions name the tiles that exist when our
  `data.lua` runs, before Space Age's. 100 tiles are missing from its list (dump), its own
  among them. How the edge looks was not seen: a headless run draws nothing.

### 5. After the blast: building on the crater (gap, measured)

- **A platform cannot be mended.** `space-platform-foundation` can be placed on `empty-space`, but
  on none of our crater tiles, `nuclear-ground` included. The foundation under the crater is gone:
  the ground and the shallow tiles hide nothing, and under `nuclear-high` lies `nuclear-ground`.
  A crusher can still be placed on `nuclear-ground`.
- **`landfill` goes on the five crater tiles tried that hold or can hold water, on every planet and
  a platform**, though Space Age's own `landfill` does not go on lava, oil or ammonia (dump).
- **`foundation` and `ice-platform` go on none of our crater tiles.**
- The mound's tile, `nuclear-high`, takes neither: as on Nauvis, it is mined first.

### 6. Base's own answer, and whether it is lost (gap, measured)

- Space Age adds three explosions to base's `atomic-rocket` projectile, each with a surface
  condition on `pressure`: `nuke-effects-vulcanus` (4000), `nuke-effects-aquilo` (100 to 600) and
  `nuke-effects-space` (0) (read, `data/space-age/prototypes/entity/explosions.lua:5127-5137`).
  Gleba and Fulgora get base's normal effect.
- What they did in the runs is in the table under 4.
- **They are lost for `atomic-bomb`:** our ammo fires a projectile named `atomic-bomb`, and no
  projectile of ours creates any of the three (dump).
- **They are kept for a reactor:** `nuclear-reactor`'s `meltdown_action` still creates base's
  `atomic-rocket` (dump). So a reactor meltdown on Vulcanus leaves lava, and an atomic bomb beside
  it leaves dry ground (inferred from the two).

## Recipes and research

- **7. Every technology can still be researched.** A search over the dump, from what can be mined
  through every recipe and technology, reached all 290 technologies and the ingredients of all our
  recipes. It ignores amounts, machines and which planet a thing is on, and takes research triggers
  other than our tests as met. In the game, the
  `testsite` and `testcount` port probes passed with Space Age on: the test sites complete
  `atomic-bomb`, `full-fission-atomics`, `compact-full-fission-weapons` and
  `compact-fusion-weapons` (measured).
- **8. Our recipes are unchanged by Space Age**, all 164 of them, `detonation-*` and
  `warhead-util-projectile-*` included (two dumps compared).
- **9. `atomic-bomb` comes earlier than Space Age puts it (design choice).** Space Age asks
  `space-science-pack` of it. Ours is completed by a 20 t test, and its prerequisites, set in
  `data-nukes-technology.lua`, need no space science (dump). Our recipe takes 50 uranium-235, in
  `TN-warhead-20--2`; Space Age's takes 100.
- **10. What moved (design choice, dump).** `kovarex-enrichment-process` now needs space science,
  so `expanded-atomics` and the nine technologies behind it do too. `artillery` now needs
  `metallurgic-science-pack`, from Vulcanus, so these wait for Vulcanus: `artillery-atomics`,
  `compact-full-fission-weapons`, `fusion-weapons` and `compact-fusion-weapons`.
- **11. No technology of ours costs a planet's science pack**, even one that waits for it (design
  choice, dump).
- **12. Atomic artillery shells need Vulcanus too (design choice).** Each is made from one
  `artillery-shell`, which Space Age makes from `tungsten-plate` and `calcite`. No recipe of ours
  uses a Space Age material directly (dump).
- **13. Our buildings go anywhere (design choice, measured).** Both test sites and the 20 t land
  mine can be placed on all five planets and on a platform. None has a surface condition.

## Items: rocket weights

Measured at runtime: `LuaItemPrototype.weight` against the silo's lift of 1,000,000 g. No item of
ours sets a weight, so the game works each out from the recipe
(<https://lua-api.factorio.com/2.1.24/auxiliary/item-weight.html>).

**14. 29 items weigh more than one rocket lifts (gap),** leaving out the `detonation-*` items,
which exist only inside a test site. In tonnes:

| Items | Weights |
|---|---|
| `nuclear-test-site`, `fusion-test-site` | 1.3, 13.0 |
| `TN-warhead-20--1`, `-20--2` | 1.2, 1.5 |
| `TN-warhead-500--1`, `-500--3`, `-1k--1`, `-1k--3` | 2.6, 1.6, 3.3, 2.5 |
| `TN-warhead-15k--1`, `-15k--2`, `-big--1`, `-big--2`, `-big--3` | 10.3, 9.3, 17.2, 15.3, 14.5 |
| `artillery-shell-atomic-`: `500t`, `1kt`, `15kt`, `2-stage-15kt`, `2-stage-100kt` | 1.3, 1.7, 4.7, 7.3, 3.7 |
| `land-mine-atomic-`: `500t`, `1kt`, `15kt`, `2-stage-15kt` | 1.3, 1.6, 5.1, 7.6 |
| `land-mine-atomic-2-stage-`: `100kt`, `1Mt`, `5Mt` | 3.8 each |
| `big-rocket-atomic-1kt`, `capsule-atomic-1kt` | 1.3, 1.3 |
| `test-pack-atomic-15kt-1`, `test-pack-atomic-2-stage-100kt-1` | 2.6, 4.3 |

- **`atomic-bomb` can fly (design choice).** It weighs 0.81 t, one to a rocket. Base gives its own
  1.5 t (read, `data/base/prototypes/item.lua:2999`), too heavy to launch. Its warhead,
  `TN-warhead-20--2`, is too heavy, though the bomb made from it is not.
- **Some weigh almost nothing (gap).** `californium`, `tritium-canister`, `nuclear-crater-mound`
  and both used-up breeder cells are 100 g, the game's default item weight, so 10,000 fit by
  weight.
- **What a rocket really refuses was not measured.** A script could put a 10.3 t warhead in a rocket
  and launch it. The limit is on what a player and a logistic request can do: the game has the
  messages *Too heavy for a rocket!* and *exceeds the rocket capacity* (read,
  `data/core/locale/en/core.cfg:1698` and `:295`).

## Enemies and buildings

All measured with the 20 t blast. Its fireball reaches 20 tiles.

- **15. Demolishers (design choice).** `full_fireball` in
  `true-nukes-refreshed/scripts/fireball-system.lua` calls `die` on each entity, and each segment
  is one. With only the tail of a medium demolisher in the fireball, its head 76 tiles away, the
  whole demolisher died, as did a big one with 300,000 health hit near the head. Outside the
  fireball, three whole ones, one of each size, lying 40 and 70 tiles away kept full health: they
  resist fire fully and explosions by 99 % on the body and 60 % on the head (dump). Base's
  `atomic-rocket` hurt none, not even at 12 tiles.
- **16. Pentapods (none).** They die in the fireball and are hurt outside it, more so nearer: at 40
  tiles a medium stomper kept 4167 of 8000 health, a big one 12,925 of 15,000. They leave their
  own corpses. Two lists do not name them: `corpseMap` in `true-nukes-refreshed/control.lua`, a
  shortcut for biters, and the types `fire_damage_entity` in `blast-system.lua` sets alight, where
  strafers and stompers are `spider-unit` (gap, read).
- **17. The platform hub (see 3).** 45 tiles from a 20 t it fell from 5000 to 1592. It resists only
  impact. In the fireball it dies, which ends the game with the error above.
- **18. Asteroids (none).** They are hurt or destroyed, as other entities are.
- **19. Space Age's buildings (none).** A recycler, a lightning collector, a tesla turret, a
  railgun turret, a cryogenic plant, a heating tower, a fusion reactor, a cargo bay, a crusher and
  an asteroid collector took damage or died with no error. So did Fulgora's ruins and Gleba's
  crops, `yumako-tree` and `jellystem`.
- **20. Resources in the crater go, as on Nauvis (design choice).** The setting
  `destroy-resources-in-crater` also removes `lithium-brine`, `fluorine-vent`, `scrap` and
  `tungsten-ore` patches.

## Not settled

- What a player or a logistic request can put in a rocket (14).
- How long a crater takes to fill in play, off Nauvis (4).
- How any of it looks: the crater's edges, the cloud and the fires over lava, ice or in space.
- Whether Space Age can be added to a save made with only these mods. Only new maps were run.
- A blast from 1 Mt up on these surfaces. The 100 kt runs the same optimised code.
- Settings other than the defaults.

## Appendix: the probe

Throwaway, never committed to the mods. The probe is a mod, `tn-sa-probe`, of three files: the
`control.lua` below, a copy of `scripts/port-probe/scenarios/`, and an `info.json` that depends on
`base`, `true-nukes-refreshed`, `warheads-refreshed` and `? space-age`. The runner starts it, as
`pwsh -NoProfile -File run.ps1 -Mode probe -Arg hub:platform:warhead-util-projectile-atomic-20t`.
`-Mode dump` and `-Mode create` made the dumps and the map, and `-With @()` the base-game dump.

The file is as last edited. Three things differed in the runs quoted:

- The `turret` case ran with `atomic-bomb` and, as a control, with `rocket`.
- The first runs of `targets` on Vulcanus made only each demolisher's head.
- The `fill` runs quoted set `c.t` as here. With 5000 in its place nothing filled in 30,000 ticks.

The three patches of finding 3, each on a copy of `true-nukes-refreshed`:

- `everyTick`: `if effects.ttl <= 0 or not effects.ids.glow.valid then`;
- `move_blast`, as its first line:
  `if not game.surfaces[blast.s] then storage.blastWaves[i] = nil return true end`;
- the thermal one was not patched: the error there is what the first two uncovered.

### `run.ps1`

```powershell
# Throwaway runner for #180: the three mods plus Space Age (or not), a data dump or one probe.
param(
    [Parameter(Mandatory)] [string] $Mode,      # dump, create, probe
    [string] $Arg = '',
    [string[]] $With = @('space-age'),
    [string[]] $Disabled = @(),
    [int] $Ticks = 20000,
    [string] $Out = '',
    [string] $TN = $env:SA_TN
)
$ErrorActionPreference = 'Stop'
$scratch = $PSScriptRoot
$env:TMP = "$scratch\tmp"; $env:TEMP = "$scratch\tmp"
$env:FACTORIO_EXE = 'D:\factorio-2.1\bin\x64\factorio.exe'
$repo = '<checkout>'
. "$repo\vendor\grado-factorio-tools\scripts\load-harness-lib.ps1"
$mods = 'true-nukes-refreshed', 'warheads-refreshed', 'true-nukes-graphics-refreshed' | ForEach-Object { "$repo\$_" }
if ($TN) { $mods = @($TN) + @($mods | Select-Object -Skip 1) }
if ($Mode -eq 'probe') { $mods += "$scratch\tn-sa-probe" }
$h = New-LoadHarness -Mods $mods -With $With
try {
    Write-HarnessModList -Harness $h -Disabled $Disabled
    $a = switch ($Mode) {
        'dump' { , @('--dump-data') }
        'create' { , @('--create', "$($h.Temp)\new.zip") }
        'probe' { , @('--test-scenario', 'tn-sa-probe/p', '--test-arg', $Arg, '--test-ticks', "$Ticks") }
    }
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $r = Invoke-Factorio -FactorioExe $h.FactorioExe -ModDirectory $h.ModDirectory -Arguments $a -OutputDirectory $h.Temp -Tag $Mode
    $log = Get-Content "$($h.Temp)\write-data\factorio-current.log"
    if ($Mode -eq 'probe') { Get-Content $r.OutFile | Where-Object { $_ -match '^PROBE ' } }
    else { $log | Where-Object { $_ -match 'Loading mod|checksum of|Warning|Error' } | Select-Object -First 80 }
    $e = Get-FactorioErrorText -Result $r
    if ($e) { '--- error ---'; $e | Select-Object -First 40 }
    if ($Out -and (Test-Path "$($h.Temp)\write-data\script-output")) {
        Copy-Item "$($h.Temp)\write-data\script-output" $Out -Recurse -Force
    }
    "$Mode $Arg exit $($r.Code) in $([int]$sw.Elapsed.TotalSeconds) s"
}
finally { Remove-LoadHarness -Harness $h }
```

### `control.lua`

```lua
-- Throwaway probe for #180. --test-arg is <case>:<planet or platform>:<projectile>.
local function say(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
  print("PROBE " .. table.concat(parts, " "))
end
local case, where, shot = string.match(script.test_arg or "", "^([^:]+):?([^:]*):?([^:]*)$")
local S = {}

local LIQUID = {vulcanus = {"lava", "lava-hot"}, gleba = {"gleba-deep-lake", "wetland-yumako", "wetland-jellynut", "wetland-blue-slime", "wetland-green-slime", "wetland-light-green-slime", "wetland-red-tentacle", "wetland-pink-tentacle", "wetland-dead-skin", "wetland-light-dead-skin"}, fulgora = {"oil-ocean-deep", "oil-ocean-shallow"},
  aquilo = {"ammoniacal-ocean", "ammoniacal-ocean-2", "brash-ice"}, nauvis = {"water", "deepwater"}}

local function generate(surface, pos, tiles)
  surface.request_to_generate_chunks(pos, math.ceil(tiles / 32))
  surface.force_generate_chunk_requests()
end

local function make_surface()
  if where == "platform" then
    local p = game.forces.player.create_space_platform{name = "probe", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
    p.apply_starter_pack()
    S.platform = p
    local s = p.surface
    generate(s, {0, 0}, 160)
    local tiles = {}
    for x = -60, 60 do for y = -20, 20 do
      if s.get_tile(x, y).name == "empty-space" then tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end
    end end
    s.set_tiles(tiles)
    return s, {x = 45, y = 0}
  end
  local s = game.planets[where].create_surface()
  generate(s, {0, 0}, 224)
  local best, bd
  for _, t in pairs(s.find_tiles_filtered{position = {0, 0}, radius = 200, name = LIQUID[where]}) do
    -- a shore: liquid here, and none a few tiles to the west
    local w = s.get_tile(t.position.x - 1, t.position.y)
    if not w.collides_with("water_tile") then
      local d = t.position.x ^ 2 + t.position.y ^ 2
      if not bd or d < bd then best, bd = t.position, d end
    end
  end
  return s, best or {x = 0, y = 0}
end

local function snapshot(surface, pos, r)
  local tiles, ents = {}, {}
  for _, t in pairs(surface.find_tiles_filtered{position = pos, radius = r}) do tiles[t.position.x .. "," .. t.position.y] = t.name end
  for _, e in pairs(surface.find_entities_filtered{position = pos, radius = r}) do
    if e.type ~= "explosion" and e.type ~= "smoke-with-trigger" and e.type ~= "particle-source" then ents[e.name] = (ents[e.name] or 0) + 1 end
  end
  return tiles, ents
end

local function report(label, surface, pos, r, before_t, before_e)
  local tiles, ents = snapshot(surface, pos, r)
  local change, same = {}, {}
  for k, old in pairs(before_t) do
    local new = tiles[k]
    if new ~= old then local key = old .. ">" .. tostring(new) change[key] = (change[key] or 0) + 1
    else same[old] = (same[old] or 0) + 1 end
  end
  local out = {}
  for k, n in pairs(change) do out[#out + 1] = k .. "=" .. n end
  table.sort(out)
  say(label, "TILES", table.concat(out, " "))
  out = {}
  for k, n in pairs(same) do out[#out + 1] = k .. "=" .. n end
  table.sort(out)
  say(label, "UNCHANGED", table.concat(out, " "))
  out = {}
  for k, n in pairs(before_e) do if (ents[k] or 0) ~= n then out[#out + 1] = k .. ":" .. n .. ">" .. (ents[k] or 0) end end
  for k, n in pairs(ents) do if not before_e[k] then out[#out + 1] = k .. ":0>" .. n end end
  table.sort(out)
  say(label, "ENTITIES", table.concat(out, " "))
end

local function fire(surface, pos, projectile)
  local e = surface.create_entity{name = projectile, position = {pos.x - 1, pos.y}, target = pos, speed = 1, max_range = 5, force = "player"}
  say("fired", projectile, "at", pos.x, pos.y, e and "created" or "NOT CREATED")
end

local cases = {}

-- One shot at a shore (or on a platform 45 tiles from the hub); tiles and entities before and after.
cases.blast = function()
  local surface, pos, r, bt, be
  local huge = string.match(shot, "15kt") or string.match(shot, "100kt")
  return {
    {1, function()
      surface, pos = make_surface()
      say("surface", surface.name, "pressure", surface.get_property("pressure"), "gravity", surface.get_property("gravity"),
        "pollutant", surface.pollutant_type and surface.pollutant_type.name or "none")
      r = string.match(shot, "100kt") and 520 or huge and 210 or 24
      if huge then generate(surface, pos, r + 64) end
      bt, be = snapshot(surface, pos, r)
      fire(surface, pos, shot)
      if S.platform then say("hub before", S.platform.hub.health, "weight", S.platform.weight) end
    end},
    {60, function()
      report("t60", surface, pos, r, bt, be)
      say("pollution", surface.get_total_pollution())
    end},
    {900, function()
      if S.platform then say("platform valid", S.platform.valid, "surface valid", surface.valid, "hub", S.platform.valid and S.platform.hub and S.platform.hub.health, "weight", S.platform.valid and S.platform.weight) end
      if not surface.valid then say("SURFACE GONE") return true end
      report("t900", surface, pos, r, bt, be)
      say("stumps", "tree-01-stump", surface.count_entities_filtered{name = "tree-01-stump"})
      say("fires", surface.count_entities_filtered{type = "fire"})
      return true
    end},
  }
end

-- What slowFill puts in a dry crater: age the crater records through the mod's own remote interface.
cases.fill = function()
  local surface, pos, bt, be
  return {
    {1, function() surface, pos = make_surface() pos = {x = pos.x - (where == "platform" and 0 or 14), y = pos.y}
      bt, be = snapshot(surface, pos, 24) fire(surface, pos, shot) end},
    {600, function()
      report("dry", surface, pos, 24, bt, be)
      local g = remote.call("True-Nukes Scripts", "getGlobal")
      local n = 0
      for _, c in pairs(g.cratersSlow) do c.t = 1000000 n = n + 1 end
      remote.call("True-Nukes Scripts", "setGlobal", g)
      say("aged records", n)
    end},
    {30000, function()
      report("filled", surface, pos, 24, bt, be)
      return true
    end},
  }
end

-- A blast that reaches the hub: at the hub, or beside it.
cases.hub = function()
  local surface, pos
  return {
    {1, function()
      surface = make_surface()
      say("hub", S.platform.hub.health, "resistances", serpent.line(prototypes.entity["space-platform-hub"].resistances))
      pos = {x = tonumber(where) or 0, y = 0}
      fire(surface, {x = S.x or 0, y = 0}, shot)
    end},
    {5, function() say("t5 platform valid", S.platform.valid, "surface valid", surface.valid, "hub", S.platform.valid and S.platform.hub and S.platform.hub.valid and S.platform.hub.health) end},
    {60, function() say("t60 platform valid", S.platform.valid, "surface valid", surface.valid, "hub", S.platform.valid and S.platform.hub and S.platform.hub.valid and S.platform.hub.health,
      "deletion", S.platform.valid and S.platform.scheduled_for_deletion) end},
    {600, function() say("t600 platform valid", S.platform.valid, "surface valid", surface.valid) return true end},
  }
end

-- A surface that goes away while its blast runs.
cases.deleted = function()
  local surface
  return {
    {1, function()
      surface = make_surface()
      fire(surface, {x = 45, y = 0}, shot)
    end},
    {30, function()
      say("destroying the platform") S.platform.destroy(0)
    end},
    {40, function() say("surface valid", surface.valid) end},
    {600, function() say("still running") return true end},
  }
end

-- Enemies and buildings at set distances from the blast, each 14 degrees apart round it.
cases.targets = function()
  local surface, pos, list
  local names = {
    vulcanus = {"small-demolisher", "medium-demolisher", "big-demolisher"},
    gleba = {"small-wriggler-pentapod", "medium-strafer-pentapod", "medium-stomper-pentapod", "big-stomper-pentapod", "gleba-spawner", "yumako-tree", "jellystem", "lickmaw"},
    platform = {"cargo-bay", "medium-metallic-asteroid", "huge-carbonic-asteroid", "asteroid-collector", "crusher"},
    nauvis = {"behemoth-biter", "behemoth-worm-turret", "biter-spawner", "steel-chest"},
    fulgora = {"fulgoran-ruin-vault", "fulgoran-ruin-colossal", "lightning-collector", "recycler", "tesla-turret"},
    aquilo = {"heating-tower", "cryogenic-plant", "fusion-reactor", "railgun-turret"},
  }
  local function state(l) return l.unit and (l.unit.valid and string.format("%.0f/%.0f", l.unit.health, l.unit.max_health) or "gone")
    or l.e and (l.e.valid and string.format("%.0f/%.0f", l.e.health, l.e.max_health) or "gone") or "not created" end
  return {
    {1, function()
      surface = make_surface()
      if not S.platform then
        -- flat ground, no liquids
        local tiles = {}
        for x = -200, 200 do for y = -200, 200 do tiles[#tiles + 1] = {name = "nuclear-ground", position = {x, y}} end end
        surface.set_tiles(tiles)
        for _, e in pairs(surface.find_entities_filtered{area = {{-200, -200}, {200, 200}}}) do if e.valid then e.destroy() end end
      end
      pos = S.platform and {x = 45, y = 0} or {x = 0, y = 0}
      list = {}
      for i, name in pairs(names[where]) do
        for _, d in pairs(S.platform and {10, 30} or {12, 40, 100}) do
          local a = i * 0.7 + d * 0.31
          local p = {x = pos.x + d * math.cos(a), y = pos.y + d * math.sin(a)}
          if S.platform then p = {x = pos.x - d, y = -15 + i * 5} end
          local l = {name = name, d = d}
          if string.match(name, "demolisher") then
            l.unit = surface.create_segmented_unit{name = name, position = p}
          else
            l.e = surface.create_entity{name = name, position = p, force = (string.match(name, "penta") or string.match(name, "biter") or string.match(name, "worm") or string.match(name, "spawner")) and "enemy" or string.match(name, "asteroid$") and "neutral" or "player"}
            
          end
          say("placed", name, d, state(l), l.unit and #l.unit.segments or l.e and l.e.type or "")
          list[#list + 1] = l
        end
      end
    end},
    {5, function() if shot ~= "" then fire(surface, pos, shot) end end},
    {20, function() for _, l in pairs(list) do say("t20", l.name, l.d, state(l)) end end},
    {400, function()
      for _, l in pairs(list) do say("t400", l.name, l.d, state(l)) end
      local n = {}
      for _, e in pairs(surface.find_entities_filtered{position = pos, radius = 150, type = {"corpse", "fire", "item-entity", "sticker", "segment", "segmented-unit", "simple-entity", "spider-leg", "spider-unit"}}) do n[e.type .. "/" .. e.name] = (n[e.type .. "/" .. e.name] or 0) + 1 end
      say("left", serpent.line(n))
      return true
    end},
  }
end

-- Rocket weights of our items.
cases.weights = function()
  return {{1, function()
    local lift = prototypes.entity["rocket-silo"].lift_weight
    say("lift", lift)
    for name, p in pairs(prototypes.item) do
      if name == "atomic-bomb" or string.match(name, "atomic") or string.match(name, "^TN%-") or string.match(name, "thermobaric") or string.match(name, "californium") or string.match(name, "tritium")
          or string.match(name, "FOGBANK") or string.match(name, "neutron%-refl") or string.match(name, "test%-site") or string.match(name, "fire%-shield") or string.match(name, "crater%-mound") then
        say("weight", name, p.weight, "stack", p.stack_size, "hidden", p.hidden, "perrocket", lift and math.floor(lift / p.weight))
      end
    end
    return true
  end}}
end

-- Building on what a blast leaves on a platform.
cases.repair = function()
  return {{1, function()
    where = "platform"
    local s = make_surface()
    for _, name in pairs({"empty-space", "space-platform-foundation", "nuclear-ground", "nuclear-shallow", "nuclear-crater", "nuclear-deep", "nuclear-high"}) do
      local tiles = {}
      for x = -40, -30 do for y = -5, 5 do tiles[#tiles + 1] = {name = name, position = {x, y}} end end
      s.set_tiles(tiles, false)
      say("on", name, "is", s.get_tile(-35, 0).name, "foundation", s.can_place_entity{name = "tile-ghost", inner_name = "space-platform-foundation", position = {-34.5, 0.5}, force = "player", build_check_type = defines.build_check_type.manual},
        "crusher", s.can_place_entity{name = "crusher", position = {-35, 0}, force = "player", build_check_type = defines.build_check_type.manual})
    end
    return true
  end}}
end

-- Can a player put this on that surface?
cases.place = function()
  return {{1, function()
    for _, w in pairs({"nauvis", "vulcanus", "gleba", "fulgora", "aquilo", "platform"}) do
      where = w
      local s = make_surface()
      local tile = w == "platform" and "space-platform-foundation" or "nuclear-ground"
      local tiles = {}
      for x = -40, -30 do for y = -5, 5 do tiles[#tiles + 1] = {name = tile, position = {x, y}} end end
      s.set_tiles(tiles)
      for _, e in pairs(s.find_entities_filtered{area = {{-42, -7}, {-28, 7}}}) do e.destroy() end
      for _, n in pairs({"nuclear-test-site", "fusion-test-site", "land-mine-atomic-20t", "land-mine", "centrifuge", "nuclear-reactor"}) do
        if prototypes.entity[n] then
          say("place", w, n, s.can_place_entity{name = n, position = {-35, 0}, force = "player", build_check_type = defines.build_check_type.manual})
        end
      end
      for _, crater in pairs({"nuclear-shallow", "nuclear-crater", "nuclear-deep", "nuclear-high", "nuclear-crater-shallow-fill"}) do
        for i, t in pairs(tiles) do t.name = crater end
        s.set_tiles(tiles, false)
        local out = {}
        for _, item in pairs({"landfill", "foundation", "ice-platform", "space-platform-foundation", "nuclear-crater-mound", "concrete"}) do
          local place = prototypes.item[item].place_as_tile_result
          out[#out + 1] = item .. "=" .. tostring(s.can_place_entity{name = "tile-ghost", inner_name = place.result.name, position = {-34.5, 0.5}, force = "player"})
        end
        say("cover", w, crater, table.concat(out, " "))
      end
    end
    return true
  end}}
end

-- A demolisher with only its tail in the fireball.
cases.tail = function()
  local surface, u
  local function list()
    local got = {}
    for i, sg in pairs(u.segments) do
      if sg.entity and sg.entity.valid then got[#got + 1] = {i = i, x = sg.entity.position.x, y = sg.entity.position.y} end
    end
    return got
  end
  return {
    {1, function() surface = make_surface() u = surface.create_segmented_unit{name = "medium-demolisher", position = {0, 0}, extended = true} end},
    {2, function()
      local got = list()
      local last = got[#got]
      say("segments", #u.segments, "with an entity", #got, "head to last", string.format("%.0f", math.sqrt((last.x - got[1].x) ^ 2 + (last.y - got[1].y) ^ 2)), "health", u.health)
      generate(surface, last, 64)
      fire(surface, last, shot)
    end},
    {22, function() say("t20 unit valid", u.valid, u.valid and u.health) end},
    {302, function() say("t300 unit valid", u.valid, u.valid and u.health, u.valid and #u.segments) return true end},
  }
end

-- Whole demolishers lying 40 tiles from the blast, one of each size at a time on its own side.
cases.beside = function()
  local surface, units = nil, {}
  return {
    {1, function()
      surface = make_surface()
      generate(surface, {0, 0}, 250)
      for i, name in pairs({"small-demolisher", "medium-demolisher", "big-demolisher"}) do
        local p = ({{x = 40, y = -20}, {x = -40, y = -20}, {x = 70, y = -20}})[i]
        units[name] = surface.create_segmented_unit{name = name, position = p, extended = true}
      end
      fire(surface, {x = 0, y = 0}, shot)
    end},
    {90, function() for n, u in pairs(units) do say("t90", n, u.valid and string.format("%.0f/%.0f", u.health, u.max_health) or "gone") end return true end},
  }
end

-- A rocket turret on a platform, loaded with atomic-bomb, and one asteroid.
cases.turret = function()
  local surface, turret, asteroid
  where = "platform"
  return {
    {1, function()
      surface = make_surface()
      turret = surface.create_entity{name = "rocket-turret", position = {40, 0}, force = "player"}
      say("inserted", turret.insert{name = shot, count = 2})
      asteroid = surface.create_entity{name = "huge-metallic-asteroid", position = {40, -25}, force = "enemy"}
      say("asteroid", asteroid and asteroid.health)
    end},
    {600, function()
      say("turret", turret.valid and turret.get_item_count(shot) or "gone", "asteroid", asteroid.valid and asteroid.health or "gone",
        "platform", S.platform.valid, S.platform.valid and S.platform.hub.health, "foundation left", surface.count_tiles_filtered{name = "space-platform-foundation"},
        "crater", surface.count_tiles_filtered{name = {"nuclear-high", "nuclear-ground", "nuclear-shallow", "nuclear-crater"}})
      return true
    end},
  }
end

-- What a rocket takes: insert each item by inserter-like insert into a ready silo, then launch to the platform.
cases.rocket = function()
  local silo, n
  local items = {"atomic-bomb", "TN-warhead-8--1", "TN-warhead-20--1", "TN-warhead-15k--1", "nuclear-test-site", "land-mine-atomic-1kt", "iron-plate", "rocket-silo"}
  return {
    {1, function()
      where = "platform" make_surface()
      n = game.surfaces.nauvis
      generate(n, {0, 0}, 64)
      local t = {} for x = -20, 20 do for y = -20, 20 do t[#t + 1] = {name = "concrete", position = {x, y}} end end
      n.set_tiles(t)
      for _, e in pairs(n.find_entities_filtered{area = {{-20, -20}, {20, 20}}}) do if e.type ~= "character" then e.destroy() end end
      silo = n.create_entity{name = "rocket-silo", position = {0, 0}, force = "player"}
      n.create_entity{name = "electric-energy-interface", position = {8, 0}, force = "player"}
      n.create_entity{name = "substation", position = {7, 5}, force = "player"}
      silo.rocket_parts = 50
      say("silo", silo.valid, "status", silo.status, "parts", silo.rocket_parts, "of", silo.prototype.rocket_parts_required)
    end},
    {60, function() silo.rocket_parts = silo.prototype.rocket_parts_required end},
    {2500, function()
      say("rocket", silo.rocket ~= nil, "status", silo.rocket_silo_status)
      local pod = silo.rocket and silo.rocket.attached_cargo_pod
      local inv = pod and pod.get_inventory(defines.inventory.cargo_unit) or silo.get_inventory(defines.inventory.rocket_silo_rocket)
      say("inventory", inv ~= nil, inv and #inv, "weight limit", inv and inv.max_weight)
      for _, i in pairs(items) do
        local got = inv.insert{name = i, count = 50}
        say("insert 50", i, "weight", prototypes.item[i].weight, "took", got, "inventory weight", inv.weight)
        inv.clear()
      end
      for _, i in pairs({"TN-warhead-15k--1", "TN-warhead-20--1", "atomic-bomb", "iron-plate"}) do
        inv.clear() inv.insert{name = i, count = 1}
        say("launch with", i, pcall(function() return silo.launch_rocket({type = defines.cargo_destination.station, station = S.platform.hub}) end))
      end
      return true
    end},
  }
end

-- A crater that hangs over the platform's edge, and what can be built on it after.
cases.edge = function()
  local surface, bt, be
  local pos = {x = 58, y = 18}
  return {
    {1, function() surface = make_surface() bt, be = snapshot(surface, pos, 24) fire(surface, pos, shot) end},
    {900, function()
      report("edge", surface, pos, 24, bt, be)
      local hidden = {}
      for _, t in pairs(surface.find_tiles_filtered{position = pos, radius = 24, name = {"nuclear-high", "nuclear-ground", "nuclear-shallow"}}) do
        local k = t.name .. " over " .. tostring(t.hidden_tile) .. "/" .. tostring(t.double_hidden_tile)
        hidden[k] = (hidden[k] or 0) + 1
      end
      say("hidden", serpent.line(hidden))
      say("weight", S.platform.weight, "tiles damaged", #S.platform.damaged_tiles)
      return true
    end},
  }
end

local steps, start
script.on_event(defines.events.on_tick, function(event)
  if not steps then steps, start = cases[case](), event.tick end
  for _, st in pairs(steps) do
    if st[1] == event.tick - start + 1 then
      if st[2]() then say("RESULT DONE") script.finish_test(true) end
    end
  end
end)
```

### The search behind finding 7

`D` is the dump, `data-raw-dump.json`, loaded with Python's `json`.

```python
def asl(x): return x if isinstance(x, list) else list(x.values()) if isinstance(x, dict) else []


def nm(i): return i[0] if isinstance(i, list) else i['name']


# reachability
def reach(D):
    have, done = set(), set()
    for t in ('resource', 'tree', 'plant', 'simple-entity', 'fish', 'unit', 'unit-spawner', 'segmented-unit', 'asteroid-chunk', 'lightning-attractor', 'spider-unit', 'container', 'simple-entity-with-owner'):
        for e in D.get(t, {}).values():
            m = e.get('minable') or {}
            for r in asl(m.get('results', [])): have.add(nm(r))
            if m.get('result'): have.add(m['result'])
            if m.get('required_fluid'): pass
            for l in asl(e.get('loot', [])): have.add(l.get('item') or l.get('name') or str(l))
    for t in D['tile'].values():
        if t.get('fluid'): have.add(t['fluid'])
        if (t.get('minable') or {}).get('result'): have.add(t['minable']['result'])
    items = {n: i for ty in D for n, i in D[ty].items() if isinstance(i, dict) and 'stack_size' in i}
    rec = {r for r, x in D['recipe'].items() if x.get('enabled', True)}
    boiled = {'steam'}
    have |= boiled
    ch = True
    n = 0
    while ch:
        ch = False
        n += 1
        for r in list(rec):
            x = D['recipe'][r]
            if all(nm(i) in have for i in asl(x.get('ingredients', []))):
                for p in asl(x.get('results', [])):
                    if nm(p) not in have:
                        have.add(nm(p)); ch = True
        for i in list(have):
            for k in ('burnt_result', 'spoil_result', 'fuel'):
                b = items.get(i, {}).get(k)
                if b and b not in have: have.add(b); ch = True
            for l in asl(items.get(i, {}).get('rocket_launch_products', [])):
                if nm(l) not in have: have.add(nm(l)); ch = True
            pr = items.get(i, {}).get('plant_result')
        for t, x in D['technology'].items():
            if t in done: continue
            if all(p in done for p in asl(x.get('prerequisites', []))):
                ok = True
                if x.get('research_trigger'):
                    tests = D.get('mod-data', {}).get('TN-nuclear-tests', {}).get('data', {}).get(t)
                    if tests: ok = all(p in have for p in asl(tests))
                else:
                    ok = all(nm(p) in have for p in asl(x['unit'].get('ingredients', [])))
                if ok:
                    done.add(t); ch = True
                    for e in asl(x.get('effects', [])):
                        if e['type'] == 'unlock-recipe': rec.add(e['recipe'])
    return have, done
```
