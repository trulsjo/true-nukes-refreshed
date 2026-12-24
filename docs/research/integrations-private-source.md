# Optional integrations against the 2.1 releases without public source

## The question

For each mod below, at its pinned 2.1 release: what was our integration written to do, does each
name our code uses still exist with the same meaning, what does the mod now do itself that
overlaps ours, which mods does it refuse, and does our `info.json` order the load rightly? For a
successor of an older mod: what has to change besides the mod's name? (#176)

| Mod | What ours was for | What still matches | What is broken |
| --- | --- | --- | --- |
| `space-exploration` 0.7.64 | Its materials, science, delivery cannon and space craters | Every name | One recipe field: **load fails** (measured) |
| `aai-vehicles-ironclad` 0.8.0 | Warheads for its mortar | Every name | Nothing found |
| `RampantArsenalFork` 1.2.0 | Warheads for the launcher of `RampantArsenal` | Every prototype name | We name only the old mod: skipped silently |
| `snip-light-artillery` 2.3.1 | Warheads for the two old light artilleries | Its guns should take our artillery shells as they are | Every name; skipped silently |
| `nuclear-fuel-21` 1.2.6 | Plutonium in warheads, for `Nuclear Fuel` | Every name | We name only the old mod: skipped silently |
| `PlutoniumBreeding` 1.3.1 | The same | The technology | The item is `plutonium-239`; skipped silently |
| `Bluetonium` 2.8.3 | The same | Item and technology | **Load fails today**, with no integration (measured) |

- **Date:** 2026-12-24. **Our code:** `4e2c591`; the three mods are the same at `d82bb7c`, the
  commit this branch starts from. **Game:** 2.1.24.
- **Measured:** run or counted here. **Read:** seen in the source or the 2.1.24 API docs.
  **Inferred:** follows from what was read, and has not been run.
- Every statement about another mod's code, and about ours, is **read** unless marked.
- What our code does for every nuclear mod (the choice of warhead material, the uranium variants)
  is in the sibling note, [*What our code does for all of them*][shared] (#174).

[shared]: https://github.com/trulsjo/true-nukes-refreshed/blob/4124be6c1dd3f376300df9469d6e2a951ea66683/docs/research/integrations-public-source.md#what-our-code-does-for-all-of-them

## Sources

Each mod was read in `.mod-cache/`, at the version `scripts/mod-sets.psd1` pins (#175). Nothing is
quoted at length: Space Exploration and AAI Vehicles: Ironclad carry a restrictive licence. A line
number is a line of that version.

**The older mods are not on disk** and were not fetched: `Nuclear Fuel`, `RampantArsenal`,
`lightArtillery` and `lightArtillery-Balanced`. "Still matches" is therefore judged against the
names our code uses. What the old mods had beyond those names cannot be compared here.

### What was run

Four headless runs of 2.1.24 through the shared `load-harness.ps1`, with the base game alone,
every other bundled mod off, and all settings at their defaults:

| Run | Mods | Result |
| --- | --- | --- |
| 1 | Ours, Space Exploration and what it requires | Load fails on our recipe |
| 2 | The same, `warheads-refreshed` patched | Loads; its `--dump-data` was read |
| 3 | Ours, `Bluetonium`, `Tintrifuge` | Load fails on the recipe `atomic-bomb` |
| 4 | A throwaway mod alone | See *What `originPos` does* |

- "Ours" is `warheads-refreshed` and `true-nukes-refreshed`, at `4e2c591`.
- The patch of run 2, on a copy: in `prototypes/compatibility/SE-weapontypes.lua`,
  `category = "delivery-cannon-weapon"` became `categories = {"delivery-cannon-weapon"}`.
- The command of run 3 is below. Run 1 names `.mod-cache/spaceex` instead, and run 2 also the
  patched copy.

```
pwsh -NoProfile -File vendor/grado-factorio-tools/scripts/load-harness.ps1 `
    warheads-refreshed true-nukes-refreshed .mod-cache/bluetonium
```

The throwaway mod of run 4 had this `control.lua`, and an `info.json` that requires `base`:

```lua
script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({0, 0}, 3)
  s.force_generate_chunk_requests()
  local function count(p, names)
    return s.count_tiles_filtered{position = p, radius = 2, name = names, limit = 1}
  end
  local none = count(originPos, {"refined-concrete"})
  s.set_tiles{{name = "refined-concrete", position = {60, 60}}}
  error("RESULT before=" .. none .. " nil-position=" .. count(originPos, {"refined-concrete"})
    .. " far-position=" .. count({-60, -60}, {"refined-concrete"})
    .. " at-tile=" .. count({60, 60}, {"refined-concrete"}))
end)
```

It printed `before=0 nil-position=1 far-position=0 at-tile=1`.

## Space Exploration

Four pieces of ours serve it:

- `true-nukes-refreshed/prototypes/nukes/compatibility/SE.lua` and
  `true-nukes-refreshed/compatibility/SE-final-fixes.lua`: its materials in our recipes, its
  science packs in our technologies.
- `warheads-refreshed/prototypes/compatibility/SE-weapontypes.lua`: warheads for the weapon
  delivery cannon, on by default (`enable-delivery-cannon-weapon`).
- `true-nukes-refreshed/scripts/crater-system-se.lua`: craters that open onto space.
- `checkAllowAchievements` in `true-nukes-refreshed/scripts/achievement-system.lua`: cheat mode
  does not cost achievements when the mod is present.

### Names

| Our name | Fate |
| --- | --- |
| `se-aeroframe-scaffold`, `se-naquium-powder`, `se-beryllium-plate` | Exist, same meaning |
| `se-rocket-science-pack`, `se-energy-science-pack-1` | Exist, same meaning |
| `space-science-pack`, item and technology | Exist, same meaning |
| `se-delivery-cannon-weapon-capsule` | Exists, same meaning |
| Recipe category `delivery-cannon-weapon` | Exists; only the weapon cannon has it (**measured**) |
| Subgroup `delivery-cannon-capsules`, equipment `dummy-defense-equipment` | Exist |
| Setting `se-delivery-cannon-artillery-timeout` | Exists, startup |
| Tiles `se-regolith`, `se-space-platform-plating`, `se-space-platform-scaffold` | Exist |
| Tiles `se-space`, `se-spaceship-floor` | Exist |
| Two icons in `__space-exploration-graphics__/graphics/icons/` | Exist (**measured**) |
| Global `se_delivery_cannon_recipes` | Exists, but does not hold the atomic bomb: see below |

We call no remote interface of the mod, and it calls none of ours, so no function name or argument
can have drifted. The contract is by prototype name instead. `scripts/delivery-cannon.lua` finds
its ammunition by taking the prefix `se-delivery-cannon-weapon-pack-` off a recipe name.

### What stops the load

**Our capsule recipes set `category`, which 2.1.24 refuses** (**measured**, run 1):

```
Error while loading recipe prototype
"se-delivery-cannon-weapon-pack-warhead-util-projectile-atomic-0_5t" (recipe): In RecipePrototype,
`category` and `additional_categories` got merged into `categories` table.
```

- The field is in the recipe that `SE-weapontypes.lua` returns from its `override`. The port
  translated the field in `weapontype-sanitise.lua`, which this recipe does not come from.
- With that one line changed, everything loads and a map is created (**measured**, run 2).
- Turning `enable-delivery-cannon-weapon` off should also let it load (**inferred**).

### The delivery cannon, once it loads

- Our 15 capsules are then packed by the weapon cannon, and each has the ammo item, the targeter
  and the flare that its script looks up by name (**measured**, run 2).
- **Its own atomic capsule stays beside ours** (**measured**, run 2). `SE.lua` clears
  `se_delivery_cannon_recipes["atomic-bomb"]`, but the mod keeps it in
  `se_delivery_cannon_ammo_recipes` (its `data.lua:187`). Its capsule takes the item
  `atomic-bomb`, which is our 20 t rocket, so there are two ways to send 20 t.
- **Kills are credited to nobody** (**inferred**). `do_payload_effect` creates the projectile with
  a force and no source entity. `atomic_weapon_hit` takes the force from the source, and falls
  back to `"neutral"`.

Ways to settle the second capsule, for Truls to choose between:

- Clear the entry in the right table, which looks like what the line was written to do.
- Drop our line and keep both.

### What `originPos` does

`atomic_weapon_hit` in `true-nukes-refreshed/control.lua` picks the crater. With the mod present it
counts the tiles named in `interesting_tiles` (`crater-system-se.lua`) within 2 tiles of
`originPos`. In that function `originPos` is defined nowhere, so it is `nil`; the parameter is
`position`.

- **A `nil` position searches the whole surface** (**measured**, run 4). With one marker tile at
  60, 60, the search with a `nil` position found it, and a search around -60, -60 did not. The API
  docs say the same of `TileSearchFilters`.
- **So the space crater is chosen by surface, not by spot** (**inferred**), for blasts up to 15 kt,
  and for 100 kt with `optimise-100kt` off. It is used wherever any generated tile of the surface
  is `se-space`, `se-regolith`, plating or scaffold.
- **In practice that is mostly right** (**inferred**). A space surface has `se-space` around it.
  Planets normally have none of the four. The mod lists three as allowed only in space
  (`tiles_only_allowed_in_space` in its `control.lua`), gives `se-regolith` a map-generation value
  that never wins, and can take all four off planets (`Zone.zone_fix_all_tiles`).
- **It even covers two floors our list lacks:** `se-asteroid` and `se-spaceship-floor`.
- **The cost** (**inferred**): on a planet the search finds nothing, so each blast looks through
  the whole surface. How long that takes was not measured.
- **Blasts of 100 kt and more differ** (**inferred**). `optimisedChunkLoadHandler` defines
  `originPos` and looks within 2 tiles. A hit on an asteroid, or in the middle of a ship's floor,
  then gets the planet crater, with its water.

`originPos` is on `CLAUDE.md`'s *Left deliberately* list, and Space Exploration makes it live. Ways
to settle it, for Truls to choose between:

- **Leave it.** Small blasts pick well by accident, at the cost of the search.
- **Use `position` alone.** The search is cheap, but small blasts gain the gap the large ones have.
- **Use `position`, and add `se-asteroid` and `se-spaceship-floor` to the list.** Both sizes then
  agree, and the search is cheap. A ship landed on a planet would then get the space crater.
- **Ask the mod whether the surface is space.** Its remote interface has
  `get_zone_from_surface_index` and `get_zone_is_space`. It would be the first call to it that we
  depend on.

### The space crater itself

- Every call it makes exists in 2.1.24, `set_hidden_tile` among them.
- `tileDown1Map` leaves plating over `se-space` as plating, and holds a line returning scaffold
  that can never run. `bigMapDown1`, for the edge of large craters, does turn plating to scaffold.
  Which was meant is not clear.
- The mod checks a ship's hull when a player or robot changes tiles
  (`scripts/spaceship-integrity.lua`). Our craters are made by script, so a hole in a ship should
  go unnoticed until its next check (**inferred**).
- The mod keeps `set-tile` effects off space tiles (`prototypes/phase-4/tile.lua`). That does not
  touch our craters, which are not made by such effects.

### Technologies

- **Our scripted tests are replaced.** `SE-final-fixes.lua` gives the tested technologies a
  `craft-item` trigger on a test pack (**measured**, run 2). `testsOf` in
  `true-nukes-refreshed/scripts/nuclear-test-system.lua` then skips them. Making the pack in a test
  site should still complete them (**inferred**).
- **One of two tests is lost** (**measured**, run 2). `compact-full-fission-weapons` asks only
  `test-pack-atomic-20t-3`; the 15 kt test set a few lines above is overwritten.
- **Two branches never run.** They test `kovarex-enrichment-process.enabled`, which is unset
  (**measured**, run 2), and unset means enabled. `expanded-atomics` keeps the prerequisite, and
  `artillery-atomics` has it through that.
- **Every technology of ours that a lab researches can be researched** (**measured**, run 2, for
  the nuclear ones): the space science lab takes all their packs, and the ordinary lab those of
  `basic-atomic-weapons`.
- **The path to fusion is not marked.** `fusion-weapons` asks `se-energy-science-pack-1`, and its
  recipe `FOGBANK` asks `se-naquium-powder`, but neither one's technology is among its direct
  prerequisites (**measured**, run 2). The load accepts that; a player finds out late.

### Overlap, refusals and order

- **It reprices the atomic bomb, and we undo it.** `prototypes/phase-2/recipe-update.lua` asks 100
  uranium-235 and 50 explosives. Our recipe, made later, has neither (**measured**, run 2).
- **Its own cannon weapons:** the plague bomb and the iridium piledriver. They do not touch ours.
- **Test sites cannot stand in space** (**inferred**): they are of type `furnace`, which the mod
  keeps off space tiles unless marked.
- **Achievements:** the mod used cheat mode for its satellite view in 1.1, and says it no longer
  does (`scripts/migrate.lua`). If that is why ours exempts it, the exemption now only excuses real
  cheating (**inferred**).
- **Refuses, of the mods we integrate:** `bobelectronics`, `bobplates`, `bobwarfare` and
  `IndustrialRevolution`. It refuses `angelspetrochem` too, which `Clowns-AngelBob-Nuclear` needs.
- **Refuses `space-age`,** so the two can never load together. It does not refuse `Krastorio2`.
- **Load order:** right, by `?` in both our mods.

## AAI Vehicles: Ironclad

`warheads-refreshed/prototypes/compatibility/aai-ironclad.lua` adds warheads, tiny to medium, for
the ship's mortar, behind the setting `enable-ironclad-mortar`.

| Our name | Fate |
| --- | --- |
| `mortar-bomb`, ammo and item | Exists, same meaning |
| `mortar-bomb-projectile-stream` | Exists, same meaning |

- This one should load and do its job (**inferred**; needs a run). The ammo is given its category as
  `ammo_category`, which our code reads, and the mortar takes that category.
- **The ship's cannon** takes ordinary `cannon-shell`, so our cannon shells should fit it with no
  code (**inferred**).
- **Our mortar warheads unlock with the warheads' technologies,** so a player can have the shells
  before the ship (**inferred**).
- **Overlap:** `mortar-cluster-bomb`, which does not touch ours.
- **Refuses:** nothing. **Load order:** right, by `?` in `warheads-refreshed/info.json`.

## Rampant Arsenal Fork

`warheads-refreshed/prototypes/compatibility/rampant-arsenal.lua` adds warheads, tiny to medium,
for the capsule launcher, behind `enable-rampant-mortar`. All of it hangs on
`mods["RampantArsenal"]`, so with the fork nothing of ours runs, and nothing says so.

| Our name | Fate |
| --- | --- |
| `grenade-capsule-ammo-rampant-arsenal`, ammo and item | Exists, same meaning |
| `grenade-capsule-stream-rampant-arsenal` | Exists, same meaning |

The mod builds both names in code: `makeAmmo` in `prototypes/Capsules.lua` and
`makeStreamProjectile` in `prototypes/utils/StreamUtils.lua` add the ends.

- **What has to change besides the name:** nothing found. The name is in three places: the tests in
  `warheads-refreshed/data.lua` and `settings.lua`, and the dependency in its `info.json`.
- **The dependency matters:** our file copies the mod's prototypes in `data.lua`. Without it the
  fork loads first only by where the two names sort (**inferred**).
- **What our warheads would fit:** everything that takes `capsule-launcher`. That is the mortar,
  and also its capsule turret, light artillery and vehicles.
- **Overlap:** a nuclear artillery shell and a nuclear landmine, both made from the item
  `atomic-bomb`, which is our 20 t rocket. The shell unlocks with our `atomic-bomb` technology.
  Their blasts use the base game's effects, not ours.
- **Refuses:** nothing, not even the mod it is a fork of.

## Snip's Light Artillery

`warheads-refreshed/prototypes/compatibility/LightArtillery-weapontypes.lua` adds warheads, tiny
and small, for either old mod, behind `enable-derpy-artillery`. Truls has decided to remove the
code for the two old mods (#170), so this is what a version for the successor would need.

| Our name | In the successor |
| --- | --- |
| `derpy-artillery-ammo`, ammo and item | `snip-light-artillery-ammo` |
| `derpy-artillery-projectile` | `snip-light-artillery-projectile` |
| `graphics/icons/artillery-shell.png` | `graphics/icons/light-artillery-shell.png`, 64 pixels high |

- **Its shell and guns keep the base game's category,** `artillery-shell`, being copies of the base
  game's. So our atomic artillery shells should already fit its turret and wagon with no code, and
  its shell the big artillery (**inferred**).
- **What an integration would add** is the smallest size: our ordinary artillery shell takes small
  to large warheads, and this one took tiny and small. The new shells would fit the big artillery
  too (**inferred**).
- Whether the old mods had a category of their own cannot be seen here.
- **Refuses:** `lightArtillery` and `lightArtillery-Balanced`.
- **Load order:** none is set. A new version would copy prototypes in `data.lua`, so it needs
  `? snip-light-artillery` in `warheads-refreshed/info.json`.

Ways to settle it, for Truls to choose between:

- A weapon type of its own, under the new names. Whether to keep `derpy` in our item and setting
  names is part of that choice.
- No code, resting on the shared category. The tiny warheads then have no artillery shell.

## The three successors of Nuclear Fuel

Our code for `Nuclear Fuel` does three things:

- `data-nukes-material.lua` in `true-nukes-refreshed/prototypes/nukes/` makes `plutonium` the
  warhead material.
- `compatibility/nuclear-fuel.lua` beside it puts `plutonium-breeding` where `expanded-atomics` and
  `californium-processing` name the Kovarex technology, and adds the uranium variants.
- The same file drops our advanced Kovarex recipe, by the hole in `dense-neutron-flux.effects` that
  the sibling note describes.

| What ours needs | `nuclear-fuel-21` | `PlutoniumBreeding` | `Bluetonium` |
| --- | --- | --- | --- |
| Item `plutonium` | Same | `plutonium-239` | Same |
| Technology `plutonium-breeding` | Same | Same | Same |
| Kovarex off by default | Yes | Yes | Yes |
| Leaves our `atomic-bomb` prerequisites | Yes | Only if it loads first | No |
| Loads beside us today | Not run | Not run | **No** (measured) |
| Refuses | `Nuclear Fuel` | `Nuclear Fuel`, `Bluetonium` | `centrifuge-tint` |

- **Cost, cheapest first:** `nuclear-fuel-21`, then `PlutoniumBreeding` close behind, then
  `Bluetonium`, clearly the costliest.
- **None is named in our code,** so with the first two our warheads stay on uranium-235, silently
  (**inferred**).
- **The tritium cells** should still burn (**inferred**): all three keep their fuel in the category
  `nuclear`, where ours are.
- **A cheap second way to our 20 t rocket.** The first two add the recipe `atomic-bomb-pu`, 6
  plutonium with processing units and explosives, unlocked by `atomic-bomb`. It makes the item
  `atomic-bomb`, which is ours. `Bluetonium` adds one only when its setting for the bomb is `both`.
- **With large atomics off,** `artillery-atomics` and others still name the Kovarex technology,
  which these mods disable. That holds for all three.
- **Two at once:** of the three, only `PlutoniumBreeding` refuses another, `Bluetonium`.
  `nuclear-fuel-21` beside either defines the same technology twice, and the last one wins
  (**inferred**). The order of the tests in our material choice would then matter.

### nuclear-fuel-21

- **Needs:** its name in the material choice, in the test in `data-nukes.lua` beside it, and as `?`
  in `true-nukes-refreshed/info.json`.
- It touches the prerequisites of `atomic-bomb` only to replace Kovarex, which ours no longer has.

### PlutoniumBreeding

- **Needs:** the same three, with a material line of its own for `plutonium-239`.
- **The order matters.** Its `data.lua` sets the prerequisites of `atomic-bomb` outright. Running
  first, as it does today, that is harmless, since ours sets them again. After ours, it would drop
  `basic-atomic-weapons`. It runs first today only because its chain of dependencies is shorter
  than ours (**inferred**), so `? PlutoniumBreeding` should say it.

### Bluetonium

**The load fails today** (**measured**, run 3), with all settings at their defaults:

```
Error while loading recipe prototype "atomic-bomb" (recipe): Key "icon" not found in property tree
at ROOT.recipe.atomic-bomb.icons[0]
```

- **Why:** its `data-updates.lua` (lines 142 and 149) builds icons from the `icon` of the ammo
  `atomic-bomb`. `warheads-refreshed` has by then replaced that ammo with one that has only
  `icons`, a form the game allows.
- **It also resets the prerequisites** of `atomic-bomb` in the same file (line 178), after our
  `data.lua` whatever the order. `basic-atomic-weapons` is lost (**inferred**).
- **Needs:** the same three changes as `nuclear-fuel-21`, a cure for the icon, and our
  prerequisites set again in a later stage.
- It requires `Tintrifuge`, which ours does not touch.

Ways to cure the icon, for Truls to choose between:

- `? Bluetonium` in `warheads-refreshed/info.json`. It then runs before the ammo is replaced, and
  our recipe for the bomb wins over its own (**inferred**). One line.
- Give our ammo `atomic-bomb` a plain `icon` as well. That could help any mod that reads it, but
  was not tried.

## Not settled

- **Only Space Exploration and Bluetonium were loaded,** and no blast was run with any mod here.
  Each **inferred** claim needs a run (#177).
- What the four older mods had beyond the names our code uses.
- Space Exploration with `Krastorio2`, which it allows, was not looked at.
- How long the whole-surface search of `originPos` takes on a large planet.
- A headless load opens no image, so no icon was checked beyond its file being there.

One bug of ours turned up on the way, outside this question. After a blast with no source entity
that clears 200 or more neutral machines, `atomic_weapon_hit` hands the string `"neutral"` to
`nukedEverything` (`true-nukes-refreshed/scripts/achievement-system.lua`), which expects a force
(**inferred**, and unlikely in play).
