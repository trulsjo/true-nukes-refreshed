# Feature gaps between this port and the 1.1 original

## The question

Are there feature gaps between this repository's port of True Nukes to Factorio 2.1 and the
original Factorio 1.1 True Nukes, especially in what happens to bomb craters when they are made
and over time afterwards? For each difference: where it arose (1.1 to Continued, or Continued to
this port), and whether it is verified by reading code, inferred, or needs an in-game run.

A save-migration loss is not a feature gap. `CLAUDE.md` already records that a Continued save
loses running blasts, the crater water-filling state and `optimisedNukes`; that is about state
carried across a mod rename, and it is not repeated here except where it touches a finding.

- **Date:** 2026-12-10.
- **Versions compared:**
  - Original: [More-Wrong/Factorio-True-Nukes][o-repo] at `f36c89b0ce88e7aaeec52597a24a89596d0a92e1`
    (2023-11-27, "Fixed issue with nil values in thermal system"), the head of its only branch,
    `master`; the repository has no tags. Its `info.json` files give True-Nukes 0.3.33,
    Warheads 0.0.18 and True-Nukes-Graphics 0.0.1, all `"factorio_version": "1.1"`.
  - Continued: `80d32ebaba38c9e2cc4b569015b3d591cac41ea9` (0.3.36, 2026-01-17), on `main` here.
  - This port: `079acc3` on this branch (0.3.37).
- **Sources:** the three trees; the vanilla Lua at tags `1.1.110` and `2.0.77` of
  [wube/factorio-data][fd]; the 2.1.24 install at `D:/factorio-2.1/` (`data/base/` and
  `doc-html/prototype-api.json`, `doc-html/runtime-api.json`); the 1.1.110 online API pages for
  `LuaSurface` and `ItemPrototype`.
- **Scope:** the three mods, base game. The optional integrations (`compatibility/`,
  `prototypes/nukes/compatibility/`, the Space Exploration crater path in
  `true-nukes-refreshed/scripts/crater-system-se.lua`) are out of scope.
- **Nothing was run in-game for this note.** No claim here about how something looks or plays
  rests on a run.

## How it was checked

The original's history is already in this repository: `f36c89b` is an ancestor of `main`, and
Continued's first commit (`7d06a47`, "Raw rename") follows it directly. The original was also
cloned fresh from GitHub to confirm that its head is the same commit and to read its README.

The code was compared with directory-to-directory diffs, ignoring whitespace and line endings:

```
git diff -w --ignore-cr-at-eol f36c89b:True-Nukes_0.3.33 80d32eb:True-Nukes_Continued_0.3.36
git diff -w --ignore-cr-at-eol 80d32eb:True-Nukes_Continued_0.3.36 HEAD:true-nukes-refreshed
```

and the same for `Warheads_*` / `warheads-refreshed` and `True-Nukes-Graphics_*` /
`true-nukes-graphics-refreshed`. Every changed runtime file was read in full in the diff. The
crater, water, fireball and thermal scripts were read in full in this tree. `git log -S` and
`git log -G` over `f36c89b..80d32eb` named the Continued commit for each change. Where a
difference comes from the API rather than the mod's code, the vanilla prototypes and the API
definitions of the three versions were compared.

Each finding is marked:

- **Verified:** read in the code or the vanilla data.
- **Inferred:** follows from code that was read, but the consequence was not observed.
- **Needs a run:** depends on how the game draws or behaves, which reading cannot settle.

## Summary

| # | Finding | Arose | Status |
|---|---|---|---|
| 1 | Crater shape, sizes per yield, boiling and chunk carving unchanged | none | Verified |
| 2 | Landfill refused crater tiles; brought back by #112 | 2.0 API | Verified data and in game |
| 3 | The crater tiles' own edge transitions are dropped | Continued | Inferred, look needs a run |
| 4 | An offshore pump at an empty crater tile pumps nothing | 2.0 API | Verified on a lab surface, kept (#121) |
| 5 | Placing crater tiles now erases hidden tiles under them | 2.0 API | Inferred, no effect |
| 6 | Water refilling unchanged, and the only change to a crater over time | none | Verified |
| 7 | Nuclear tests: progress, counts and two-test research gone | Continued | Verified |
| 8 | `multi-force-500t` can no longer unlock | Continued | Verified |
| 9 | `thermobaric-wave-fire`: 30 times the damage, 10 times the life | Continued | Verified |
| 10 | Thermobaric warheads do more damage | Continued | Verified |
| 11 | The nuclear test site lost its fire resistance | Continued | Verified |
| 12 | The blast flash shrank instead of fading; fade brought back by #120 | Continued | Verified code and with graphics |
| 13 | The mod's recipes no longer take productivity modules | 2.0 API | Verified data, inferred |
| 14 | Port changes that differ from the original on purpose | this port | Verified |

## Craters when they are made

### 1. Crater shape, sizes per yield, water boiling and chunk carving are unchanged

**Verified.** Between the original and this port, `true-nukes-refreshed/scripts/crater-system.lua`,
`true-nukes-refreshed/scripts/crater-util.lua` and `true-nukes-refreshed/scripts/water-system.lua`
differ only in `global` becoming `storage` (Continued, `eb507c0`). The port did not touch
them, nor `true-nukes-refreshed/scripts/fireball-system.lua` or
`true-nukes-refreshed/scripts/thermal-system.lua`.

That covers:

- the crater rings (`nuclear-deep`, `nuclear-crater`, `nuclear-shallow`, `nuclear-ground`,
  `nuclear-high`) and their noise in `nukeTileChangesHeightAware`,
  `nukeTileChangesHeightAwareHuge` (used when `crater_external_r > 150`) and `circularNoise` /
  `tileNoise`;
- water inside the fireball turned into empty crater of the same depth (the "boiling");
- `set_hidden_tile(..., "nuclear-ground")` under the rim, so mining `nuclear-high` (it yields
  `stone`) leaves scorched ground;
- resource removal under `destroy-resources-in-crater`;
- the chunk-by-chunk path for the optimised blasts (`atomic_weapon_hit_optimised`,
  `optimisedChunkLoadHandler`, `chunk_loaded`, `chunk_loaded_outer`) and the
  `on_chunk_generated` handler that carves craters into chunks generated later.

The radii for each yield are the arguments passed in the `on_script_trigger_effect` handler in
`true-nukes-refreshed/control.lua`, and that handler is unchanged apart from
`global.nukeBuildings` becoming `storage.nukeBuildings`; the file's `game.active_mods` became
`script.active_mods` in `optimisedChunkLoadHandler` and `atomic_weapon_hit`.
`true-nukes-refreshed/settings.lua` is identical in all three
versions (an empty diff), so every crater and scaledown setting carries over.

Decoratives in the fireball: Continued renamed the rock decoratives in `decorativeMap`
(`true-nukes-refreshed/scripts/fireball-system.lua`) to their 2.0 names (`rock-tiny` to
`tiny-rock` and so on, `45f6bd3`). Every name the map converts a decorative into exists in the
2.1.24 base data. One key, `puberty-decal`, exists in 1.1 and not in 2.1, so it never matches; no
decorative is lost by it. **Verified** by searching `data/base/prototypes` in factorio-data
`1.1.110` and the 2.1.24 install for each name.

The fireball still kills or destroys every entity in it and turns trees in the thermal zone into
`tree-01-stump`, which the 2.1 base data still makes (from `type_name .. "-stump"` in
`data/base/prototypes/entity/trees.lua` line 4898). The `LuaEntity` and `LuaEntityPrototype`
members these scripts read (`tree_stage_index`, `tree_stage_index_max`, `resistances`) exist in
the 2.1.24 runtime API; `max_health` became `get_max_health(quality)` in Continued.

### 2. Landfill could no longer be placed on crater tiles, until #112

**Verified** in the vanilla data, and in game for #112 (the last paragraph below).

In 1.1 the landfill item may be placed on any tile without the `ground-tile` layer:
`place_as_tile = {result = "landfill", condition_size = 1, condition = { "ground-tile" }}`
(factorio-data `1.1.110`, `base/prototypes/item.lua` line 943). `PlaceAsTile` has no
`tile_condition` in 1.1 ([1.1.110 ItemPrototype][api11-item]). The crater tiles carry
`water-tile` and not `ground-tile`, so they took landfill. The original's tile file says this is
on purpose: "Having water-tile prevents placing paths, ground-tile prevents placing landfill"
([original `data-nuke-terrain.lua` L162, L266][o-terrain-162]).

From 2.0 the landfill item also has a whitelist of tile names:
`tile_condition = {"water", "deepwater", "water-green", "deepwater-green", "water-shallow",
"water-mud"}` (factorio-data `2.0.77`, `base/prototypes/item.lua` line 1120; the same in the
2.1.24 install, `data/base/prototypes/item.lua` line 1113). None of the mod's crater tiles is on
it, and before #112 nothing in the three mods added them: there was no `tile_condition` and no
reference to `landfill` in any prototype file.

So: in 1.1 a player could landfill a crater as soon as it formed. In Continued, and in this port
before #112, landfill went down only where the crater had refilled all the way to a base tile
(`water`, `deepwater` or `water-mud`, see finding 6). The empty crater tiles (`nuclear-deep`,
`nuclear-crater` and the shallow ring, `nuclear-shallow`) and the fill tiles
(`nuclear-crater-shallow-fill`, `nuclear-deep-shallow-fill`, `nuclear-deep-fill`) refused it.
The ghost-keeping code in `fastFill` and `slowFill`
(`true-nukes-refreshed/scripts/water-system.lua`) is unchanged, but a landfill ghost can only have
been placed on a tile that accepts landfill.

**Brought back by #112** (Truls's choice, 2026-12-11): `true-nukes-refreshed/data-final-fixes.lua`
appends the six crater tiles to `data.raw.item.landfill.place_as_tile.tile_condition`, and
changes nothing where the item, its `place_as_tile` or that list is missing. This diverges from
Continued, so it is a change to offer upstream. A mod that rebuilds that list after this mod's
`data-final-fixes.lua` drops them again. The port probe `landfill` places landfill from a
player's cursor on each of the six tiles, on base `water`, which takes it, and on base
`water-wube`, which is not on the list and refuses it: on 2.1.24, every crater tile refused it
before the change and took it after. It then makes a real crater, a 20 t blast by a pond, with
`deepwater` at the crater's centre (#124), which left `nuclear-deep`, `nuclear-crater`,
`nuclear-crater-shallow-fill` and `nuclear-shallow`. A tile of each took landfill from the cursor,
and another had its landfill ghost built by construction robots over a crater tile of any kind;
before the change the cursor was refused on all four, and no robot built over a crater tile. In
those runs no `nuclear-deep-shallow-fill` or `nuclear-deep-fill` tile was left at the probe's
step, tick 600, so only the tiles set by script test those two.

### 3. The crater tiles' own edge transitions are dropped

**Verified** that the data sets properties 2.1's `TilePrototype` does not have; **inferred** that
the game ignores them; how the craters look as a result **needs a run with graphics**.

In 1.1 the shallow, crater and rim tiles set `transitions` to the mod's own water-style
transition lists ([L175][o-terrain-175], [L192][o-terrain-192], [L277][o-terrain-277]); the
original README says the rim's raised look depends on that "tile-transition magic". Continued
(`eb507c0`) renamed the assignments to `transition` and added `empty_transitions = false`
([Continued L178-L179, L196-L197, L282-L283][c-terrain-178]). In 2.0 and 2.1 neither is a
`TilePrototype` property: `transition` and `empty_transitions` belong to `TileTransitionsVariants`,
under `variants` (the 2.1.24 `prototype-api.json` lists `transitions` but not `transition` or
`empty_transitions` on `TilePrototype`; base `nuclear-ground` puts `transition` inside `variants`,
`data/base/prototypes/tile/tiles.lua` line 1945). **Inferred:** the game does not read them. They
do not stop the load, as the port loads on 2.1.24 with them set (`CLAUDE.md`, *State*), but no
source here shows how the game treats a property its prototype does not have. All three
`empty_transitions` lines also set it on `nuclear_shallow`, not on the tile each block builds.

The property 1.1 used is still there: the 2.1.24 `TilePrototype` has a top-level `transitions`,
an array of `TileTransitionsToTiles` (`to_tiles`, `transition_group` and the `TileTransitions`
fields). So Continued renamed the assignments away from a property 2.x reads, to one it does
not. The mod's 1.1 lists are arrays of tables with `to_tiles` and `transition_group`
(`make_generic_transition_template` in the original's `data-nuke-terrain.lua`); whether the rest
of each table fits 2.1's `TileTransitions` was not checked.

The tiles are `table.deepcopy` of base `nuclear-ground`, so they keep its `transitions`
(`nuclear_ground_transitions`, line 1954 of the same 2.1 file). Inferred: crater edges are drawn
with scorched-ground edges rather than the mod's water-style edges, and the rim may not look
raised. Separately, the tiles' `layer` values (8 to 10, rim 128, and sand set to 11 to 13) were
kept, but in 2.0 `layer` became an offset within a `layer_group`, so the drawing order against
base tiles may differ from 1.1. Whether either is visible needs a run.

Renaming the assignments back to `transitions` may not be enough to make the old transitions work
again: the template code in
`true-nukes-refreshed/prototypes/nukes/data-nuke-terrain.lua` still builds 1.1-shaped
definitions (the high-resolution half commented out, the global `water_transition_group_id` and
the 1.1 file paths), so it would need porting and a look in-game.

### 4. An offshore pump at an empty crater tile pumps nothing

**Inferred, then run on 2.1 (#121); the 1.1 half stays inferred.** In 1.1 the offshore pump
has a fixed `fluid = "water"` and is placed by its collision with the `water-tile` layer
(factorio-data `1.1.110`,
`base/prototypes/entity/entities.lua` lines 2783 and 2797). Inferred from that: it could stand
on the edge of an empty crater tile and pump water. In 2.1 the pump takes its fluid from the
tile under its `fluid_source_offset` (`OffshorePumpPrototype` has no fluid of its own;
`TilePrototype.fluid`), and placement is by `tile_buildability_rules` on `water_tile` (2.1.24
`data/base/prototypes/entity/entities.lua` line 1928). The empty crater tiles are copies of
`nuclear-ground` and have no `fluid`. The fill tiles copy `water-mud` and `water`, which have
`fluid = "water"`. So a pump on dry crater can probably still be built but gets nothing. This is
likely closer to sense than the 1.1 quirk.

Run and settled on #121 (2026-12-12), on a lab surface with patches of each tile, not in a real
crater: a pump facing `nuclear-crater` or `nuclear-deep` can be built and pumps nothing, a
player cannot build one facing `nuclear-shallow`, and one facing `nuclear-crater-shallow-fill`
pumps water; Truls kept this. The other two fill tiles were not run: that they pump water is
from the data above.

### 5. Placing crater tiles now erases hidden tiles under them

**Inferred, no effect found.** The 2.1.24 `LuaSurface::set_tiles` says "Placing a non-mineable
tile will erase hidden and double hidden tiles"; the 1.1.110 online description, as fetched for
this note, has no such sentence.
The crater tiles other than `nuclear-high` are not mineable. So a crater over concrete or a path
loses the tile hidden under it. Nothing in the mod reads a hidden tile except through
`set_hidden_tile` under the rim, and neither `clearAllCraters` nor the water filling restores
land, so no player-facing effect was found.

## Craters over time

### 6. Water refilling is unchanged, and is the only change to a crater over time

**Verified.** In all three versions the only thing that changes a crater after the blast is
water:

- `fastFill`, every tick from the `on_tick` handler in `true-nukes-refreshed/control.lua`, lets
  water in `storage.cratersFast` areas (8 by 8 tiles) run into lower neighbouring crater tiles,
  one depth step at a time, and puts out fires on the tiles it floods;
- `slowFill`, every 1207 ticks (`script.on_nth_tick(1207, water.slowFill)`), waits 30 rounds per
  chunk in `storage.cratersSlow` and then seeds water at random in crater tiles with no
  connection to water, with odds that grow with time;
- `check_fill` registers the chunks the optimised path carves.

These differ from the original only in `global` becoming `storage`. A crater that fills becomes
base `water-mud`, `water` or `deepwater`. Nothing turns `nuclear-ground` or `nuclear-high` back
into grass, sand or dirt, regrows trees or puts decoratives back, in any of the three versions.
The port's `craters` probe (`scripts/port-probe/control.lua`) treats those two tiles as permanent
and expects `nuclear-crater-shallow-fill` to appear within 1800 ticks of a 20 t blast by a pond;
it was not run for this note.

Two claims in the original README are not backed by its 0.3.33 runtime code, so they are not
gaps: that "the mod will place ghost landfill across the pool, and set drones to dig up the
crater rim", and that the filling "can be toggled in the settings". Landfill ghosts and
`order_deconstruction` appear only in `menu-simulations/control-script.lua`, which no
`data.lua` loads in any version (the `require` lines are commented out in the original too), and
no setting turns filling off. #31 later ported the menu simulations and deleted that file.

Fallout and fire, which also outlast the blast, are engine entities with no script after they
are made:

- **Radiation clouds:** `dangerous-radiation-cloud` and `lingering-radiation-cloud` in
  `true-nukes-refreshed/prototypes/nukes/data-radiation.lua` are deep copies of base
  `poison-cloud` with fixed durations (60 and 300 seconds). Base `poison-cloud` has the same
  radius (11), damage (8 poison) and cooldown (30) in 1.1.110 and 2.1.24. Their definitions are
  unchanged from the original. **Verified.**
- **Radiation ticking:** `radiation-cloud`
  (`true-nukes-refreshed/MushroomCloudInBuilt/radiation_noise.lua`), which the fallout also
  makes, is a `smoke-with-trigger` lasting 120 seconds that plays the ticking sound. It differs
  from the original only in its `__true-nukes-refreshed__` file paths. **Verified.**
- **Pollution:** `surface.pollute` under `nukes-cause-pollution` is unchanged. **Verified.**
- **Fires:** `nuclear-fire` changed only in `emissions_per_second` becoming a table, the 2.x form
  of the same 0.005 pollution (Continued); `thermobaric-wave-fire`, which nuclear blasts also
  light on crater water tiles and as `nuke-random-fires`, changed a lot (finding 9).

What *is* lost over time is migration, not a feature: the water-filling state and
`optimisedNukes` of a Continued save, as `CLAUDE.md` records.

## Other gaps

### 7. Nuclear tests: progress, counts and two-test research gone

**Verified,** 1.1 to Continued: `eb507c0`, "Bare minimum for boot", gave the technologies
`scripted` research triggers; `67db808`, "Version bump with fixes", replaced them with
`craft-item` triggers and rewrote the test system (its changelog entry, 0.3.35, says "RESEARCH
SYSTEM IS BACK BOIS"). Between them, `718db06` commented the scripted triggers out and restored
the test packs as research ingredients, and `f0d29a9` put the scripted triggers back.

In 1.1 ([`nuclear-test-system.lua`][o-test]) each detonation at a test site added one to
`global.nuclearTests[force][test-pack]`, and `reevaluateResearch` set `force.research_progress`
for the current research from those counts, completing it when every test-pack ingredient was
covered. It ran on each detonation and on `on_research_started`, and printed the tests still
needed (`script-text.required-tests`). Test packs were research ingredients
([`data-nukes-technology.lua` L184, L261, L416-L426, L554][o-tech-184]); the detonation recipe made
only the `detonation…` item ([`data-nukes-buildings.lua` L43][o-build-43]).

In Continued and this port (`true-nukes-refreshed/scripts/nuclear-test-system.lua`) the counting is
commented out and the `on_research_started` handler is gone. The detonation recipe also yields
the test pack (`recipe.main_product`, in `true-nukes-refreshed/prototypes/nukes/
data-nukes-buildings.lua`), each affected technology gets a `craft-item` `research_trigger`, and
`testDetonation` marks researched the first unresearched technology whose trigger item is that
pack and whose prerequisites are all researched. What follows:

- **No partial progress, no counts kept, no "tests still needed" message.** `nuclearTests` stays
  empty, which is why `CLAUDE.md` says it holds nothing to lose.
- **A test done early no longer counts.** In 1.1 a detonation before the technology was
  available was still counted. Now `testDetonation` skips a technology with unresearched
  prerequisites. Whether the engine's `craft-item` trigger counts a craft made before the
  technology is available **needs a run**.
- **`compact-full-fission-weapons` needs one test, not two,** when the californium path exists.
  In 1.1 it took a 15 kt (or 1 kt) test pack *and* a 20 t-3 pack. Continued sets
  `research_trigger` from the 15 kt pack or, failing that, the 1 kt pack (an `if`/`elseif`),
  then sets it again from the 20 t-3 pack, so the 20 t-3 one wins
  ([Continued L420, L424, L433][c-tech-420]). The 1.1 "both" cannot be expressed as one
  `craft-item` trigger.
- These technologies keep their `unit` table as well as the trigger (for example
  `compact-full-fission-weapons`' `unit = {count = 1, ingredients = {}, time = 1}`). The 2.1 API
  says only that each is mandatory when the other is missing; which one the game uses when both
  are set was not checked here. The `testsite` probe (`scripts/port-probe/control.lua`) checks
  that a 20 t detonation researches `atomic-bomb`; `testsite15` checks only that the 15 kt
  detonation happens, and names no technology.

The port changed only the recipe `categories` and the test site's `result_inventory_size`
(1 to 2) so the site accepts warheads on 2.1 (`CLAUDE.md`, #23/#24), and the stray `1` in the
test-pack result is kept on purpose (`CLAUDE.md`, *Left deliberately*).

Options, not a choice: keep the trigger-based system (Continued's, simple, works with 2.x
technology screens); restore counting with a `scripted` trigger and `research_progress` (closer
to 1.1, more code, diverges from Continued); or keep it and note the two-test loss on an issue.

### 8. `multi-force-500t` can no longer unlock

**Verified,** follows from finding 7. `building_detonated`
(`true-nukes-refreshed/scripts/achievement-system.lua`) unlocks `multi-force-500t` only when
another force's `storage.nuclearTests` entry holds `test-pack-atomic-500t-1`. Nothing writes
`nuclearTests` since Continued, so the achievement cannot unlock. It is still defined in
`true-nukes-refreshed/prototypes/nukes/data-nukes-achievements.lua`.

### 9. `thermobaric-wave-fire` does 30 times the damage and lives 10 times longer

**Verified,** Continued (`eb507c0`, "Bare minimum for boot"). In `true-nukes-refreshed/data.lua`
the fire's `damage_per_tick` went from `13 / 60` to `130 / 20` (0.217 to 6.5 per tick) and
`initial_lifetime` from 5 to 50 ([original L25, L38][o-data-25];
[Continued L25, L38][c-data-25]). The commit gives no reason. This fire is what thermobaric
blast waves leave (`move_blast` in `true-nukes-refreshed/scripts/blast-system.lua`), what
`atomic_weapon_hit` lights on water tiles inside `fire_outer_r` (`nuclear-fire` goes on the
others), what `nuke-random-fires` scatters, and what the explosion prototypes in
`true-nukes-refreshed/prototypes/nukes/data-nuke-explosions.lua` create. So it changes what a
nuclear blast leaves burning. Whether it is a balance choice or a port mistake is not known.

### 10. Thermobaric warheads do more damage

**Verified,** Continued (`eb507c0`). In
`true-nukes-refreshed/prototypes/thermobarics/data-thermobaric-warheads.lua` each size's fire
damage went from 0.1 to 1 and its explosion damage from 600 to 1200. No reason given.

### 11. The nuclear test site lost its fire resistance

**Verified,** Continued (`67db808`). In 1.1 both test sites had 70 % fire resistance
([original `data-nukes-buildings.lua` L161-L167][o-build-161]). In Continued and this port the
`nuclear-test-site` (the furnace in
`true-nukes-refreshed/prototypes/nukes/data-nukes-buildings.lua`) has none; the
`fusion-test-site` keeps it. No reason given.

### 12. The blast flash shrank instead of fading, until #120

**Verified** in code, Continued (`45f6bd3`, `de5df8e`), and run with graphics for #120 (the last
paragraph below). In the flash's
transition phase, 1.1 faded the `flashBase` light's intensity:
`rendering.set_intensity(flashBase, 1 - ftProgress)` ([original L136][o-mush-136]). Continued
sets its scale instead: `flashBase.scale = math.max(1 - ftProgress, 0.001)`
([Continued L136][c-mush-136]), and the port's `everyTick`
(`true-nukes-refreshed/MushroomCloudInBuilt/control.lua`) had the same until #120.
`LuaRenderObject.intensity` exists in
2.1.24, so the change is not forced by the API. The other `rendering.set_*` calls were turned
into the equivalent 2.x properties.

Run on #120 (2026-12-12), on 2.1.24: at the start of the transition the flash light's scale
fell in one tick from 80 to 1 for a 20 t blast and from 20 to 1 for a 2 t one, and its intensity
stayed at 1 until it was gone. Those figures are from a headless run of both blasts; a run with
graphics, of the 20 t blast alone, logged the same 20 t figures and showed the jump in stills.
Truls brought the fade back: the transition now
sets the flash light's intensity to `1 - ftProgress`, clamped to 0 to 1, and leaves its scale at
the first phase's last value, as 1.1 did. `1 - ftProgress` ends the transition at
`2 - 5 * light_scale`, so the light fades to nothing for the blasts of 4 t and up, to 0.75 for the
2 t, and not at all for the 0.1 t and 0.5 t, whose value never falls below 1. 1.1 set the same
intensities, without the clamp. Only the 2 t and 20 t were run.

### 13. Productivity modules no longer work on the mod's own recipes

**Verified** in the data, 1.1 to Continued (the 2.0 API); the effect on play is **inferred**.

In 1.1 a productivity module could only be used on recipes in its `limitation` list (base
`productivity_module_limitation()`, factorio-data `1.1.110`, `base/prototypes/item.lua` line 3,
used at lines 2201, 2222 and 2243), and the mod added its recipes to that list for every
productivity module: `californium-processing` and `advanced-californium-processing` when
californium is the small-boom material; `tritium-breeder-fuel-cell`,
`advanced-tritium-breeder-fuel-cell`, `tritium-extraction` and `advanced-tritium-extraction` when
tritium is the fusion material; and always `advanced-kovarex-enrichment-process`, `FOGBANK` and
`neutron-reflector`.

The port keeps that code unchanged (the two `productivity-module` blocks near the end of
`true-nukes-refreshed/prototypes/nukes/data-nukes-intermediate.lua`). In 2.x a module has no
`limitation`: the 2.1.24 `prototype-api.json` lists none on `ModulePrototype`, and a recipe takes
productivity only when it sets `RecipePrototype.allow_productivity`, which defaults to `false`.
The loop checks `.limitation` first, so on 2.1 it does nothing, without an error, and no recipe
in `true-nukes-refreshed/` or `warheads-refreshed/` sets `allow_productivity`. So none of the
nine recipes takes a productivity module, where in 1.1 all that exist did.

Options, not a choice:

- **Set `allow_productivity = true` on each of the nine recipes that exists.** This restores 1.1's
  behaviour. Neither version marks a catalyst on `advanced-kovarex-enrichment-process` (20
  uranium-235 in, 21 out, as in base kovarex), so productivity there multiplies the whole output,
  as it did in 1.1. 2.x can exclude the catalyst with `ignored_by_productivity`, as base
  `kovarex-enrichment-process` does (2.1.24 `data/base/prototypes/recipe.lua` lines 2579-2584);
  doing so would differ from 1.1.
- **Leave it.** The recipes stay without productivity, a quiet change from 1.1, and the dead loop
  stays as Continued has it.

### 14. Port changes that differ from the original on purpose

**Verified,** this port; each fixes behaviour the original had. The 0.3.37 changelog
(`true-nukes-refreshed/changelog.txt`) lists all but the `destroy-everything` one (`853fdee`),
which it does not mention:

- `damage_entity` (`true-nukes-refreshed/scripts/blast-system.lua`) cuts blast damage to a tenth
  for every 2.x rail type (`rail_types`), not only `straight-rail` and `curved-rail`, and checks
  `collision_mask.layers` for flying vehicles.
- A blast weaker than an entity's flat explosion resistance no longer heals it (`math.max(0, …)`).
  The same pattern in `thermal-system.lua`'s fire-resistance branch is unchanged in all three.
- `destroy-everything` can now unlock from an optimised (100 kt and above) blast:
  `atomic_weapon_hit_optimised` counted with `limit = 200` and then required `>= 1000`
  ([original L212, L240][o-ctl-212]), so it never could in 1.1 or Continued.
- `lose-nuke` reads 2.x `get_contents()` entries and now unlocks.
- `clearAllCraters` searched for a tile `nuclear-crater-fill` that does not exist
  ([original L470][o-ctl-470]); it now uses `nuclear-crater-shallow-fill`. In every version it
  turns crater into water, never back into land.
- `getGlobal` and `setGlobal` use `storage`. The remote interface otherwise has the same six
  functions as the original.

### Checked and the same

- **Settings:** `true-nukes-refreshed/settings.lua` is identical to the original's. Warheads
  gained startup settings in Continued (`enable-magazine`, `enable-shotgun-*` and others), which
  only add switches.
- **Graphics mod:** `true-nukes-graphics-refreshed/data.lua` differs from the original only in
  its mod path.
- **Menu simulations:** already switched off in the original's `data.lua`. Ported by #31.
- **Atomic bomb prerequisite:** `rocket-control-unit` became `processing-unit`, because 2.0
  removed the former.

## Not checked

- Whether the mod portal had a 1.1 release after 0.3.33 that is not on GitHub.
- How the crater tiles look on 2.1: the dropped transitions, the tile `layer` order and the rim
  (finding 3). This needs a run with graphics.
- The flash (finding 12) was run with graphics later, for #120.
- What a pump at an empty crater tile does (finding 4) was run on a lab surface later, for #121.
  Landfill on crater tiles (finding 2) was checked in game later, for #112.
- Which of `unit` and `research_trigger` the game uses when a technology has both, and whether a
  `craft-item` trigger counts a craft made before the technology is available (finding 7).
- Whether Continued's damage and lifetime changes (findings 9 to 11) were meant.
- The Space Exploration crater system and every optional integration; Space Age planets, whose
  liquids and tiles the crater and water code does not know.
- The decorative list against 2.0.77 (only 1.1.110 and 2.1.24 were compared).
- Warheads prototype changes beyond the files named above, and the locale files.
- Performance, including the slowdown after a 15 kt blast (#29).

[o-repo]: https://github.com/More-Wrong/Factorio-True-Nukes
[fd]: https://github.com/wube/factorio-data
[api11-item]: https://lua-api.factorio.com/1.1.110/prototypes/ItemPrototype.html#place_as_tile
[o-terrain-162]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/prototypes/nukes/data-nuke-terrain.lua#L162
[o-terrain-175]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/prototypes/nukes/data-nuke-terrain.lua#L175
[o-terrain-192]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/prototypes/nukes/data-nuke-terrain.lua#L192
[o-terrain-277]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/prototypes/nukes/data-nuke-terrain.lua#L277
[c-terrain-178]: https://github.com/Daimonfire1/Factorio-True-Nukes_Continued/blob/80d32ebaba38c9e2cc4b569015b3d591cac41ea9/True-Nukes_Continued_0.3.36/prototypes/nukes/data-nuke-terrain.lua#L178-L283
[o-test]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/scripts/nuclear-test-system.lua#L1-L57
[o-tech-184]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/prototypes/nukes/data-nukes-technology.lua#L184
[o-build-43]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/prototypes/nukes/data-nukes-buildings.lua#L43
[c-tech-420]: https://github.com/Daimonfire1/Factorio-True-Nukes_Continued/blob/80d32ebaba38c9e2cc4b569015b3d591cac41ea9/True-Nukes_Continued_0.3.36/prototypes/nukes/data-nukes-technology.lua#L420-L433
[o-data-25]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/data.lua#L25-L38
[c-data-25]: https://github.com/Daimonfire1/Factorio-True-Nukes_Continued/blob/80d32ebaba38c9e2cc4b569015b3d591cac41ea9/True-Nukes_Continued_0.3.36/data.lua#L25-L38
[o-build-161]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/prototypes/nukes/data-nukes-buildings.lua#L161-L167
[o-mush-136]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/MushroomCloudInBuilt/control.lua#L136
[c-mush-136]: https://github.com/Daimonfire1/Factorio-True-Nukes_Continued/blob/80d32ebaba38c9e2cc4b569015b3d591cac41ea9/True-Nukes_Continued_0.3.36/MushroomCloudInBuilt/control.lua#L136
[o-ctl-212]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/control.lua#L212-L240
[o-ctl-470]: https://github.com/More-Wrong/Factorio-True-Nukes/blob/f36c89b0ce88e7aaeec52597a24a89596d0a92e1/True-Nukes_0.3.33/control.lua#L470
