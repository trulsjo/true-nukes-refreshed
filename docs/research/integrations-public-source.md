# Optional integrations against the 2.1 releases with public source

## The question

For each mod below, at its latest 2.1 release: what was our integration written to do, does each
name our code uses still exist with the same meaning, what does the mod now do itself that
overlaps ours, which mods does it refuse, and does our `info.json` order the load rightly? (#174)

| Mod | What ours was for | What still matches | What is broken |
| --- | --- | --- | --- |
| `bobelectronics` 3.0.1 | Bob's circuits in warheads | The meaning of both circuits | Both item names: load fails |
| `bobplates` 3.0.3 | Bob's fuel in thermobarics | The meaning of the fuel | The item name: load fails |
| `bobwarfare` 3.0.3 | Bob's casings and cordite; drop his atomic shell | Rocket ammo, icons, the technology | 7 names: load fails |
| `Krastorio2` 2.1.4 | K2 materials, and warheads for K2 guns | `low-density-structure`, `piercing-rounds-magazine` | Every K2 name: load fails |
| `Krastorio2-spaced-out` 2.0.19 | Nothing; K2's code runs with it | `lithium`, by the mod's own repair | The rest of K2's names |
| `PlutoniumEnergy` 1.9.2 | Plutonium in warheads | Every name | Breeder fuel switch, dead code |
| `Atomic_Overhaul` 1.4.3 | Plutonium in warheads, its science item | Every name, at its default setting | Its atomic bomb replaces ours; "simple" setting; no dependency |
| `Clowns-Nuclear` 2.1.01 | Plutonium in warheads | Every name, without Angel's | `plutonium-239` with Angel's Petrochem |
| `Clowns-AngelBob-Nuclear` 2.1.02 | Prerequisites, as it disables Kovarex | The technologies | `plutonium-239` never exists: load fails |
| `apm_nuclear_ldinc` 0.32.30 | Its plutonium pellet and science pack | Every name | Tritium cells fit no reactor |
| `Aircraft-space-age` 2.3.5 | Nothing in code; load order only | The jet still takes the fire shield | We name `Aircraft`, which has no 2.1 release |

"Load fails" is **inferred** throughout: no game was run for this note.

- **Date:** 2026-12-23. **Our code:** `4e2c591`. **Game:** 2.1.24.
- **Measured:** run or counted here. **Read:** seen in the source at the commit below.
  **Inferred:** follows from what was read, and has not been run.
- Every statement about another mod's code is **read** at its commit below unless marked.
- Two shared facts carry most of the inferences. A recipe that names an item which does not exist
  stops the game loading. All mods' `data.lua` run first, then all `data-updates.lua`, then all
  `data-final-fixes.lua`, each round in dependency order.

## Sources

The latest 2.1 version of each mod is from `https://mods.factorio.com/api/mods/<name>/full`
(**measured** 2026-12-23). "Same" means the `info.json` at the commit has the portal's version.
That the zip on the portal holds the same files was not checked; that needs the download (#175).

| Mods | Repository | Commit | Against the portal |
| --- | --- | --- | --- |
| Bob's three | [modded-factorio/bobsmods][bobs] | `8dcd8759c53c`, tag `v3.0-patch3` | Same |
| `Krastorio2` | [raiguard/Krastorio2][k2] | `881d30931bfe`, tag `v2.1.4` | Same |
| `Krastorio2-spaced-out` | [Polka37/Krastorio2-Spaced-Out][k2so] | `3aed3abf67f5` | Same |
| `PlutoniumEnergy` | [JohnTheCoolingFan/PlutoniumEnergy][pe] | `f849fd5de60d`, tag `v1.9.2` | Same |
| `Atomic_Overhaul` | [Xman1109/Atomic_Overhaul][ao] | `2fe3bd7e6628` | Same |
| Both Clowns mods | [Pezzawinkle/MadClowns][clowns] | `d4c8d0ad0f40` | Same |
| `apm_nuclear_ldinc` | [ldinc/apm-mods][apm] | `7c831a0d2191`, `master` | **0.32.30 here, 0.32.31 there** |
| `Aircraft-space-age` | [nicholasgower/Aircraft-Space-Age][air] | `78374be77ff3` | Same |

- The default branch of Bob's repository, `main`, is still the 2.0 series, so the tag was read.
- No branch of `ldinc/apm-mods` holds 0.32.31 (portal, 2026-12-06). Its changes are unknown here.
- `C:\src\factorio\_reference\Krastorio2` is 2.1.3, older than the release, so it was not used.

[bobs]: https://github.com/modded-factorio/bobsmods/tree/8dcd8759c53c9de70aa934a51e0798379c4b5181
[k2]: https://codeberg.org/raiguard/Krastorio2/src/commit/881d30931bfe44d3d57d04b0410eb0c01e9e2946
[k2so]: https://github.com/Polka37/Krastorio2-Spaced-Out/tree/3aed3abf67f59ea3ab5aa76b009ff5b8f13a6b86
[pe]: https://github.com/JohnTheCoolingFan/PlutoniumEnergy/tree/f849fd5de60dfe2d3e9cfc504e4321829753e535
[ao]: https://github.com/Xman1109/Atomic_Overhaul/tree/2fe3bd7e662802a47581d37291440b993e0c702d
[clowns]: https://github.com/Pezzawinkle/MadClowns/tree/d4c8d0ad0f40b7ad32722cdf9d049967c5d5f1fc
[apm]: https://github.com/ldinc/apm-mods/tree/7c831a0d21913d6dc12568c97c1c3363468201ad
[air]: https://github.com/nicholasgower/Aircraft-Space-Age/tree/78374be77ff347819336bd479a209784dc345019

## What our code does for all of them

Our code is **read**, at `4e2c591`.

- **The warhead material.** `true-nukes-refreshed/prototypes/nukes/data-nukes-material.lua` picks
  `boomMaterial` and `computer` by which mods are present. Several nuclear mods at once is legal:
  the last test wins, in the order apm, Clowns, Nuclear Fuel, PlutoniumEnergy, Atomic Overhaul.
  A player can name another item in a startup setting, so "load fails" is said of the defaults.
- **Uranium variants.**
  `true-nukes-refreshed/prototypes/nukes/compatibility/add-basic-uranium-nukes.lua` adds four
  recipes that build warheads from uranium-235. The apm, Atomic Overhaul, Clowns and PlutoniumEnergy
  files all require it. Beyond `computer` it names base-game items and our own.
- **The breeder fuel switch never runs.** `apm-nuclear.lua` and `plutonium-energy.lua`, in the same
  folder, mean to move our two tritium cells to the mod's breeder fuel. The test is
  `data.raw.technology["tritium-breeder-fuel-cell"]`, and that is an item, never a technology.
  It was so in the 1.1 original too (`f36c89b`). The line behind the test also sets
  `fuel_category`; 2.1.24 has only `fuel_categories` (**measured**, `ItemPrototype` in
  `doc-html/prototype-api.json`). Correcting the test alone would therefore not be enough.
- **Dropping the advanced Kovarex recipe.** The apm and Clowns files set
  `dense-neutron-flux.effects[1] = nil`. The other effects stay at 2 and up, so the list has a
  hole. How 2.1.24 reads that was not tried.

## Bob's Electronics, Bob's Plates

Ours swaps circuits and thermobaric fuel. Bob's 2.0.0 put `bob-` before every name, recorded in
each mod's `migrations/*_2.0.0.json`. Migrations rename things in saves, not in another mod's code.

| Our name | Where in ours | Fate |
| --- | --- | --- |
| `superior-circuit-board` | `computer` in `data-nukes-material.lua` | Now `bob-superior-circuit-board`, same meaning |
| `circuit-board` | `circuit_type` in `data-thermobaric-warheads.lua` | Now `bob-circuit-board`, same meaning |
| `enriched-fuel` | `fuel_type` in `data-thermobaric-warheads.lua` | Now `bob-enriched-fuel`, same meaning |
| `advanced-oil-processing` | `data-thermobaric.lua` | Base-game technology, exists |

- As named, the missing items stop the load (**inferred**).
- `data-thermobaric.lua` picks Bob's prerequisites and then overwrites them on the next line, as
  the original did. It looks harmless: `bob-enriched-fuel` is unlocked by
  `advanced-oil-processing`, which comes before `rocket-fuel` (**inferred**).
- **Overlap:** Plates has its own `bob-plutonium-239` with the technologies
  `bobingabout-enrichment-process` and `bob-plutonium-fuel-cell`, and deuterium fuel cells. Our
  code uses none of them, so with Bob's alone our warheads stay on uranium-235.
- **Refuses:** nothing. **Load order:** right, by `?` on both in `true-nukes-refreshed/info.json`.

## Bob's Warfare

`warheads-refreshed/prototypes/compatibility/bobs-weapontypes.lua` rebases rockets, magazines and
shotgun shells on Bob's parts. `true-nukes-refreshed/prototypes/nukes/data-nukes.lua` removes his
atomic artillery technology.

| Our name | Fate |
| --- | --- |
| `bob-rocket`, ammo and projectile | Exist, same meaning |
| `rocket-body` | Now `bob-rocket-body` |
| `bullet-casing` | Now `bob-bullet-casing` |
| `cordite` | Now `bob-cordite` |
| `bullet-magazine` | Now `bob-bullet-magazine` |
| `shotgun-shell-casing` | Now `bob-shotgun-shell-casing` |
| `better-shotgun-shell` | Now `bob-better-shotgun-shell` |
| `better-shotgun-projectile` | Now `bob-better-shotgun-projectile` |
| `piercing-rounds-magazine` | Base-game ammo, exists |
| `__bobwarfare__/graphics/icons/bullet-magazine.png` | Exists, 32 x 32 (**measured**) |
| `__bobwarfare__/graphics/icons/shotgun-shell.png` | Exists, 32 x 32 (**measured**) |
| Technology `bob-atomic-artillery-shell` | Exists; our removal still works |

- **How it fails** (**inferred**): the copy of the missing `bullet-magazine` is `nil`, and
  `weapontype-sanitise.lua` then indexes it, a Lua error. With that fixed, the missing ingredients
  would stop the load next.
- **The magazine icon:** ours gives it as a bare path, which `appearance-util.lua` takes as 64
  pixels. The file is 32, so a run with graphics may refuse it (**inferred**). The shotgun icon
  gives its size.
- **Left over:** his recipe, item and projectile `bob-atomic-artillery-projectile` stay without a
  technology to unlock them.
- **Overlap:** his own atomic artillery shell, and changed damage on the base game's
  `atomic-rocket` and `atomic-bomb-wave`.
- **Refuses:** nothing. **Load order:** right, by `?` in both our mods.

## Krastorio 2

Version 2.0.0 put `kr-` before every name and spelled `material` in the rifle as `materiel`
(`migrations/2.0.0.json`).

`true-nukes-refreshed/prototypes/nukes/compatibility/K2.lua` replaces the ingredients of FOGBANK
and the neutron reflector:

| Our name | Fate |
| --- | --- |
| `imersite-powder` | Now `kr-imersite-powder` |
| `rare-metals` | Now `kr-rare-metals` |
| `energy-control-unit` | Now `kr-energy-control-unit` |
| `lithium` | Now `kr-lithium` |
| `nitric-acid`, fluid | Now `kr-nitric-acid` |
| `low-density-structure` | Base-game item, exists |

`warheads-refreshed/prototypes/compatibility/K2-weapontypes.lua` adds weapon types for K2 guns:

| Our name | Fate |
| --- | --- |
| `piercing-rounds-magazine` | Exists; K2 makes it pistol ammo with realistic weapons |
| `armor-piercing-rifle-magazine` | Now `kr-armor-piercing-rifle-magazine` |
| `armor-piercing-anti-material-rifle-magazine` | Now `kr-armor-piercing-anti-materiel-rifle-magazine` |
| `heavy-rocket`, item and ammo category | Now `kr-heavy-rocket` for both |
| `basic-railgun-shell` | Now `kr-basic-railgun-shell` |
| `explosive-turret-rocket` | Now `kr-explosive-turret-rocket` |
| Projectile `pistol-ammo-2` | Now `kr-piercing-rounds-magazine-projectile` |
| Projectile `rifle-ammo-2` | Now `kr-armor-piercing-rifle-magazine-projectile` |
| Projectile `anti-material-rifle-ammo-2` | Now `kr-armor-piercing-anti-materiel-rifle-magazine-projectile` |
| Projectile `basic-railgun-projectile` | Now `kr-basic-railgun-projectile` |
| Projectile `explosion-turret-rocket-projectile` | Now `kr-explosion-turret-rocket-projectile` |

- **Two ways to fail** (**inferred**): the railgun and turret-rocket types copy `nil`, a Lua error
  as with Bob's; and the missing ingredients stop the load.
- **One way to fail silently** (**inferred**): the pistol, rifle and anti-materiel types sit behind
  a test for the old rifle magazine name. It is now always false, so they are skipped unnoticed.
- **The hook is still right.** K2 makes its rifle ammo in its own `data-updates.lua`, only when its
  setting `kr-realistic-weapons` is on (the default). `warheads-refreshed/data-updates.lua` reads
  our file again at that stage, so it would find the ammo under the new name.
- **The big rocket's category never took effect.** Ours sets `category`, and
  `weapontype-sanitise.lua` reads `ammo_category`, in 1.1 as well. K2 moves `atomic-bomb` to
  `kr-heavy-rocket` in its `data-updates.lua`. Ours then replaces that item with one in the
  category `rocket` (**inferred**), so it would fit the ordinary launcher and not K2's heavy one.
- **`true-nukes-refreshed/compatibility/K2-final-fixes.lua`** sets the atomic bomb's test pack
  again. The scripted trigger from `addTest` has taken that over, so the file looks redundant
  (**inferred**).
- **What K2 does to our technologies:** it adds the prerequisite `kr-military-5` to `atomic-bomb`,
  sets its unit count to 1500, and adds the unlock `kr-nuclear-artillery-shell`. Its
  `data-final-fixes.lua` takes the automation, logistic, military and chemical packs out of
  technologies that use `space-science-pack`, which reaches our fusion ones (**inferred**).
- **Overlap:** `kr-nuclear-artillery-shell`, `kr-nuclear-turret-rocket`, antimatter shells and
  rockets, and `kr-tritium`, which it gets from a centrifuge or fuel reprocessing. Ours is a
  separate `tritium-canister`.
- **Refuses:** `Clowns-Nuclear`, which we also integrate, and `bobequipment`,
  `bobvehicleequipment`, `brave-new-world`, `Annotorio`, `HdProcessedMetal`, `KS_Power`,
  `KS_Combat`, `Krastorio`, `Krastorio-graphics`, `ModularLife`, `Power Armor MK3`,
  `PowerAndArmor`, `SimpleSilicon`, `custom_power_armor_fix` and `laborat`.
- **Load order:** right, by `?` in both our mods.

## Krastorio 2 Spaced Out

No code of ours names it. It requires `Krastorio2` and `space-age`, so all our K2 code runs with
it, and every K2 name above is missing in the same way, with one exception:

| Our name | Fate |
| --- | --- |
| `lithium` | Exists as Space Age's item; the mod turns it into `kr-lithium` in every recipe |

- The change is in its `prototypes/final-fixes/enforce-k2-items.lua`. It covers `lithium` but not
  `rare-metals`, `imersite-powder`, `energy-control-unit` or `nitric-acid`, so the load still
  fails (**inferred**).
- **What moves under our weapon types:** it hides the technologies `kr-rocket-turret` and
  `kr-railgun-turret`. K2's turret rockets then unlock with Space Age's `rocket-turret`, and its
  railgun shells with `railgun`.
- **What it adds to blasts:** Space Age's surface effects, on K2's nuclear and antimatter
  projectiles and on the base game's `atomic-rocket`. Our own projectiles are not in its list
  (`prototypes/updates/base/weapons-realistic.lua`).
- **Refuses:** `factorioplus`. It sets `space_travel_required`.
- **Load order:** it is in no dependency list of ours. Nothing we read needs it first today.
  Code that named its prototypes would.
- It cannot be separated from Space Age, whose support is still an open decision of Truls's.

## Plutonium Energy

`plutonium-energy.lua` in `true-nukes-refreshed/prototypes/nukes/compatibility/` puts our
technologies behind plutonium breeding and removes the mod's own bomb technology.

| Our name | Fate |
| --- | --- |
| Item `plutonium-239` | Exists, same meaning |
| Technology `nuclear-breeding` | Exists; now researched by crafting plutonium-239 |
| Technology `plutonium-atomic-bomb` | Exists; now unlocks an atomic artillery shell; we remove it |
| Fuel category `nuclear-breeder` | Exists, but our switch to it never runs |

- This one should load and mostly do its job (**inferred**; needs a run).
- **The tritium cells** stay in the category `nuclear`. They burn in the base game's reactor, not
  in the mod's `breeder-reactor`, which takes only `nuclear-breeder`. Tritium can still be made.
- **Left over:** the removed technology's recipe and item cannot be unlocked.
- **Overlap:** plutonium magazines and cannon shells, and `plutonium-atomic-artillery-shell`.
- **Refuses:** nothing, but `Atomic_Overhaul` refuses it. **Load order:** right, by `?`.

## Atomic Overhaul

`atomic-overhaul.lua` adds a prerequisite. `atomic-overhaul-final-fixes.lua`, in
`true-nukes-refreshed/compatibility/`, rewrites the units of our technologies.

| Our name | Fate |
| --- | --- |
| Item `plutonium` | Exists at every setting, same meaning |
| Technology `nuclear-fuel-reprocessing` | Base-game technology, exists |
| `research-data` | Exists only with `ao-complexity-level` at `full`, the default |

- **It replaces our atomic bomb** (**inferred**). Its
  `prototypes/vanilla-changes/atomic-bomb.lua` runs in `data-updates.lua` and defines the recipe
  and ammo `atomic-bomb` anew, firing the base game's `atomic-rocket`. `warheads-refreshed` makes
  ours in the same stage. It depends on nothing, so it runs first, and Atomic Overhaul's wins. The
  player would get a vanilla blast instead of our 20 t one. With K2 present Atomic Overhaul skips
  that file.
- **At the `simple` setting** our final fixes name the missing `research-data`, which should stop
  the load (**inferred**).
- **With `enable-nuclear-tests` off** and the compact full-fission technology on, our file calls
  `next` on an empty unit's first ingredient, a Lua error (**inferred**).
- **The test packs** it writes into units are redundant beside the scripted triggers from `addTest`
  (**inferred**).
- **Overlap:** its own atomic bomb, X17 weapons and a breeder reactor. In `full` it also adds the
  prerequisite `plutonium-processing` and `research-data` to `atomic-bomb`.
- **With `Clowns-Nuclear`** it hides `plutonium` and moves its recipes to `plutonium-239`, while
  our material choice still ends on `plutonium`.
- **Refuses:** `PlutoniumEnergy`, which we also integrate, and `heat-furnace`.
- **Load order: not set.** It is in no dependency list of ours. Its `data.lua` comes before ours
  today only by where the two names sort (**inferred**).

Ways to settle the atomic bomb, for Truls to choose between:

- `? Atomic_Overhaul` in `warheads-refreshed/info.json`, so ours is made last. It is one line, and
  the mod's own bomb is lost.
- Remove or restore the prototype in `data-final-fixes.lua`. No new order, but more code.
- Leave the mod's bomb in place. Then the 20 t rocket is missing from our set.

## Clowns' Nuclear, and Clowns' AngelBob Nuclear

`clowns-nuclear.lua` in `true-nukes-refreshed/prototypes/nukes/compatibility/` serves both.

| Our name | Mod | Fate |
| --- | --- | --- |
| Item `plutonium-239` | Clowns-Nuclear | Exists only without `angelspetrochem` |
| Technology `thermonuclear-bomb` | Clowns-Nuclear | Exists; our removal still works |
| Technology `nuclear-fuel-reprocessing-2` | AngelBob | Exists, same meaning |
| Technology `nuclear-fuel-reprocessing` | Base game | Exists |

- **With Angel's Petrochem** the mod uses Angel's `angels-plutonium-239` instead. Ours then names
  a missing item, and the load fails (**inferred**).
- **AngelBob always has that problem** (**inferred**). It requires `Clowns-Processing`, which
  requires `angelspetrochem`. At our default settings the two cannot load together.
- **The prerequisites we move** are set by position. Those positions still hold the right ones, and
  the change is still needed, as AngelBob disables `kovarex-enrichment-process`.
- **AngelBob resets** the prerequisites of `atomic-bomb` to `centrifuging-2` in its
  `data-updates.lua`, after ours, so ours are lost where that technology exists (**inferred**).
- **A doubt about AngelBob itself:** its `more-overrides.lua` adds an ingredient of
  `type = "name"`. That may stop its own load, with or without us (**inferred**).
- **Overlap:** the recipe `plutonium-atomic-bomb` makes the item `atomic-bomb` from 20 processing
  units, 10 explosives and 10 plutonium. The `atomic-bomb` technology unlocks it, so it is a second
  way to our 20 t bomb. There are also nuclear and thermonuclear artillery shells behind the
  setting `artillery-shells`, off by default.
- **Refuses:** nothing, but `Krastorio2` refuses `Clowns-Nuclear`.
- **Load order:** right, by `?` on both.

## Amator Phasma's Nuclear (ldinc)

Read at 0.32.30, one release behind the portal. `apm-nuclear.lua` moves prerequisites,
`data-nukes-technology.lua` adds the mod's science pack to our technologies, and
`true-nukes-refreshed/compatibility/APM-final-fixes.lua` sets the units of `atomic-bomb`.

| Our name | Fate |
| --- | --- |
| Item `apm_oxide_pellet_pu239` | Exists, same meaning |
| Technology `apm_nuclear_breeder` | Exists, same meaning |
| `apm_nuclear_science_pack` | Exists; now a plain item, not a tool, which 2.1 allows in a unit |
| Fuel category `apm_nuclear_breeder` | Exists, made in `apm_lib`; our switch never runs |
| Technology `nuclear-fuel-reprocessing` | Base-game technology, exists |
| Technology `thermonuclear-bomb` | Not in this mod; removing it does nothing |

The names are written out in its source, not built in code.

- This one should load (**inferred**; needs a run).
- **No reactor burns our tritium cells** (**inferred**). In `data-updates.lua` the mod sets every
  reactor's fuel to its own four categories, and ours are still in `nuclear` because the switch
  never runs. The fusion weapons cannot then be made. That matters more here than with Plutonium
  Energy, whose players keep the base game's reactor.
- **Our atomic bomb costs 15 more plutonium pellets** (**inferred**). The mod changes the recipe
  `atomic-bomb` in its `data-updates.lua`, after `warheads-refreshed` has made ours, and adds the
  pellets on top of our warhead.
- **Its final fixes** replace uranium-235 and uranium-238 with its own pellets in all recipes, ours
  included. That also turns our uranium variants into pellet recipes, which fits the mod.
- **Overlap:** none in weapons. It removes the Kovarex and base-game reprocessing recipes, which is
  why ours moves the prerequisites, and it raises the price of the bomb as above.
- **Refuses:** nothing. **Load order:** right, by `?` in `true-nukes-refreshed/info.json`.

## Aircraft

No code of ours names a prototype of it. `? Aircraft` came in the commit that added the fire
shield, `a0a5b21` (2020-11-24, version 0.1.0). Our `README.md` says that shield "makes a huge
difference for the jet in the aircraft mod". So the dependency most likely marks that pairing
(**inferred**; the commit does not say).

- **The pairing still works on paper:** the shield, `fire-shield-equipment` in
  `true-nukes-refreshed/data.lua`, has the category `armor`. The grids of the jet, gunship and
  flying fortress all accept `armor` (`prototypes/equipment-grid.lua`).
- **It needs no load order** (**inferred**): `armor` is the base game's category, and neither mod
  reads the other's prototypes.
- **The name is out of date.** `Aircraft` has no 2.1 release (latest 1.9.0, for 2.0, which itself
  requires `Aircraft-space-age`). `Aircraft-space-age` is the mod for 2.1, and despite its name it
  only optionally uses Space Age. As written, our dependency does nothing on 2.1.
- **Overlap:** its guns take ordinary `bullet`, `rocket` and `cannon-shell` ammo, so our warheads
  in those categories should fit them (**inferred**). Its own ammo, `napalm` and
  `high-explosive-cannon-shell`, does not touch ours.
- **Refuses:** nothing.

## Not settled

- **Nothing was loaded.** Each **inferred** failure needs the mods themselves (#175) or a stub.
- `apm_nuclear_ldinc` 0.32.31 was not seen.
- Whether 2.1.24 accepts the hole in `dense-neutron-flux.effects`.
- Whether `Clowns-AngelBob-Nuclear` loads at all on its own.

Two bugs in `data-nukes-material.lua` turned up on the way, with or without these mods, and both
are in the original. The custom `light-material` setting changes `computer`, and the custom
`dead-material` setting changes `boomMaterial`.
