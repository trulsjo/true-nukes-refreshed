# Popular mods that would be natural future integrations

## The question

Which popular mods with a 2.1 release, that neither the original True Nukes nor Continued
integrated, would fit these mods best? This is #186, on the map #170. It is a shortlist for Truls,
who decides. Nothing here is a plan to build, and no spec on the map waits for it.

- **Date:** 2026-12-23. All downloads below were read that evening from the mod portal.
- **Our code:** `4e2c591` on `main`.
- **Not done:** nothing was run, loaded or measured, and no mod zip was downloaded.

## Shortlist

Size of the work is a rough guess: **small** is one weapontype file with its setting and locale, or
a material name; **medium** adds prototypes or game behaviour of its own; **large** changes how our
blasts work, or needs the other mod's author.

| # | Mod | Downloads, 2026-12-23 | What an integration would do | Work | Space Age | Known clash |
|---|---|---|---|---|---|---|
| 1 | [Bigger Artillery][p-bigart] | 87,290 | A shell for the big gun, able to carry 1 Mt and up | Small | No | None found |
| 2 | [Cannon Turret][p-vtk] | 44,438 | Atomic and thermobaric magazines for the turret | Small | No | Our cannon shells do not fit it |
| 3 | [Krastorio 2 Spaced Out][p-k2so] | 67,437 | Extend the Krastorio 2 revival to it | Small to medium | Yes | Our old Krastorio 2 code runs with it |
| 4 | [Cerys][p-cerys] | 82,538 | Use its plutonium as the bomb material | Small | Yes | None found |
| 5 | [Maraxsis][p-maraxsis] | 90,711 | Make blasts behave under water; warheads for its submarines | Large | Yes | Likely: our crater tiles |
| 6 | King Jo's bombers: [B-2][p-b2], [B-17][p-b17], [B-29][p-b29] | 20,783; 19,234; 6,510 | Atomic and thermobaric bombs to drop | Medium | No | Not known, source not public |
| 7 | [Ballistic Missile Program][p-bmp] | 396, first released 2026-12-05 | Our warheads on its missiles | Medium to large | Yes | None found |
| 8 | [Advanced Artillery Remotes Continued][p-aar] | 17,597 | Correct blast radius for its cluster remote | Small to medium | No | Yes: it aims atomic shells too close together |
| 9 | [Orbital Ion Cannon][p-kux] | 107,858 | An orbital strike with our blast | Medium | No | None found |
| 10 | [SA-T1 Atomic Tank][p-sat] and [Mammoth MK3][p-mammoth] | 10,157; 16,904 | Our warheads in their atomic chamber | Small to medium | No | Not known, source not public |

## How the mods were found and ranked

The portal's [list of 2.1 mods][p-list] held 7,977 mods (read). It was searched over name, title and
summary for six roles: weapons and turrets, artillery and missiles, vehicles, nuclear, enemies, and
planets and overhauls. The list carries no tags. Just under 80 mods were then read one by one at
`https://mods.factorio.com/api/mods/<name>/full`.

**The ranking is fit first, then cost, and downloads only third.** Total downloads count every
version a mod ever had, so an old mod leads whether or not it is used on 2.1. To correct for that:

- Among all 7,977 mods the median is 226 downloads and the top tenth starts at 9,783 (read, counted
  from the list). Everything here but the Ballistic Missile Program is in that top tenth, except
  the B-29, which is listed with its two siblings.
- Each role was also sorted by the portal's own `score`, whose formula the portal does not explain
  in the list. It was used only to bring recent mods into view, not to rank them.
- A mod under two months old could enter on fit and activity. One did, at 7.

**What makes an integration cheap.** `warheads-refreshed` combines each warhead with each entry of
the `weaponTypes` table (`warheads-refreshed/prototypes/generate-all.lua`). An entry names an ammo
item and a projectile to copy, and a size range; the files in
`warheads-refreshed/prototypes/compatibility/` are short examples (read). So a mod that brings its
own ammo is a small job, while a mod whose gun takes vanilla ammo needs nothing: our shells carry
the vanilla category. The exception is in the next section.

The marks below: **read** means read at the source linked, **inferred** means it follows from what
was read but was not seen happening.

## Found on the way: our cannon shells carry the ammo category `bullet`

This matters to numbers 2 and 5, and it is a possible bug of its own.

- `weaponTypes["cannon-shell"]` in `warheads-refreshed/prototypes/basegame-weapontype-add.lua` sets
  `ammo_category = "bullet"`, and so do the three shotgun entries (read).
- `warheads-refreshed/prototypes/weapontype-sanitise.lua` prefers that field to the category of the
  copied item, and `combine` in `warheads-refreshed/prototypes/warhead-weapontype-combination.lua`
  puts it on the generated ammo (read).
- The vanilla tank cannon takes `cannon-shell` and the vanilla shotguns take `shotgun-shell` (read,
  `data/base/prototypes/item.lua` in the 2.1.24 install).
- The original set no category there, so its shells took the vanilla one. Continued added `bullet`
  in `eb507c0`, "Bare minimum for boot" (read).

So atomic cannon shells should be refused by the tank's cannon and accepted by machine guns
(inferred). It needs a run before anything is concluded.

## The shortlist, one by one

### 1. Bigger Artillery

It adds a large artillery turret with a default range of 2,800 tiles, and an automatic and a manual
mode (read, [settings][r-bigart-set] and [portal][p-bigart]). Its gun is a copy of the vanilla
artillery cannon (read, [`bertha.lua`][r-bigart]), so our artillery shells should already load in it
(inferred).

An integration would give it a shell of its own. `weaponTypes["artillery-shell"]` stops at size
`large`, which is 40, and the two-stage warheads that reach 1 Mt and more have a `preciseSize` of 48
and 56 in `true-nukes-refreshed/prototypes/nukes/data-nukes-warheads-create.lua` (read). A shell
that only this gun takes would deliver them. How large a yield to allow is a balance question. The
shell needs its own ammo category, and the turret must accept it. The README already warns against
automatic fire with atomic shells, and the range makes that worse.

[Bigger Artillery (Balanced)][p-bigartb], 10,003 downloads, is a fork that excludes the first
(read). The same work probably covers both (inferred); its public repository is older than its 2.1
release.

### 2. Cannon Turret

VortiK's turret fires magazines of tank shells, with its own ammo category `cannon-shell-magazine`
by default. A setting makes it take plain `cannon-shell` ammo instead, or both (read,
[`data.lua`][r-vtk-data] and [`cannon-turret.lua`][r-vtk-turret]). An integration is one weapontype
copying its [magazine item and projectile][r-vtk-ammo], which is what the original did for other
guns. The range is about 30 tiles by its description, so small yields only, or the turret dies with
its target (inferred). Because of the category described above, our present cannon shells would not
load in it with any setting (inferred). The mod is MIT and has been kept up since 2017 (read).

### 3. Krastorio 2 Spaced Out

It joins Krastorio 2 with Space Age, and **it depends on `Krastorio2` itself** (read,
[portal][p-k2so]). Every `mods["Krastorio2"]` test in our code is therefore true with it, so the
revival the map plans for Krastorio 2 decides whether it loads at all (inferred).

That code looks out of date. `true-nukes-refreshed/prototypes/nukes/compatibility/K2.lua` asks for
`rare-metals` and `imersite-powder`, and
`warheads-refreshed/prototypes/compatibility/K2-weapontypes.lua` for `basic-railgun-shell`. Spaced
Out, which works on the same mod, uses `kr-rare-metals`, `kr-imersite-powder` and
`kr-basic-railgun-shell` (read, [its repository][r-k2so]). A failed load is likely (inferred).

The extra work is a check with Spaced Out on top of the Krastorio 2 one, then research and recipes
that follow its changed order. It also has antimatter shells that a "bigger than 1 Gt" idea could
use, but that is new content, not an integration.

### 4. Cerys

A moon of Fulgora with its own plutonium cycle. It defines `plutonium-238` and `plutonium-239`, and
a hydrogen bomb and a neutron bomb made from them (read, [`recipe.lua`][r-cerys]).

The bomb material is chosen in `true-nukes-refreshed/prototypes/nukes/data-nukes-material.lua`, and
the name it picks for Plutonium Energy is the same `plutonium-239` (read). So one more `mods` test
does the core of it. A player can already get it by setting `boom-material` to `custom` (inferred).
Two choices go with it: bombs would then wait for Cerys, unless the uranium recipes stay as they do
for Plutonium Energy, and its hydrogen bomb is a nuke of its own beside ours. Cerys also hides much
of Plutonium Energy when both are present (read, [`plutonium-energy.lua`][r-cerys-pe]), so the three
together need a look.

### 5. Maraxsis

An ocean planet under water, and the most downloaded planet mod the search found (read). Our blasts
should go more wrong here than on the other planets listed:

- Its own nukes turn only named sea-floor tiles into underwater versions, 12 tiles out, from a
  script of its own (read, [`nukes.lua`][r-mar-nukes]). Ours writes `nuclear-deep`,
  `nuclear-crater` and the like by name, whatever the surface
  (`nukeTileChangesHeightAware` in `true-nukes-refreshed/scripts/crater-system.lua`), and later
  fills craters with vanilla water tiles (`true-nukes-refreshed/scripts/water-system.lua`) (read).
  The result would be dry crater ground and surface water on the sea floor (inferred).
- It patches the vanilla projectile `atomic-rocket` to add its effects (read,
  [`nuke-effects.lua`][r-mar-eff]). Our `atomic-bomb` item fires a projectile named `atomic-bomb`,
  as `combine` names both alike (read), so the patch does not reach it (inferred).

Its submarines fire `cannon-shell` ammo (read, [`submarine.lua`][r-mar-sub]), so atomic torpedoes
are the natural weapon, once our cannon shells have that category. Its "fat man" artillery shell is
made from the item `atomic-bomb`, which our mod keeps under that name (read). The size depends on
what #181 decides for the game's own planets. If blasts get a table of behaviour per surface, this
is an entry in it.

### 6. King Jo's bombers

Bombers are the most natural carriers missing here, and these three are built for it: the B-2's only
weapons are bombs, and the B-17 and B-29 have "various bombs" (read, on the three portal pages). An
integration adds a bomb weapontype for them, perhaps with a larger size for the B-2. All three share
the author's `kj_vehicles` and `kj_fuel`, and
[Aircraft Realism][p-realism] for take-off and landing (read).

No public repository is listed, so the ammo categories and how a bomb falls are unknown. Reading
them needs the zips, by the route the map set for fetching mods. In the air the planes cannot be hit
by anything but "flak" damage (read), so the bomber survives its own blast (inferred). The licence
is CC BY-NC-SA 4.0 (read). Copying prototypes while the game loads ships none of their files.

### 7. Ballistic Missile Program

New, small and the closest fit in design. Launchers have a slot for a separate warhead item, heavier
warheads fly less far, and the ICBM reaches 42,000 tiles. It has high explosive, cluster, kinetic
and MIRV warheads, and **no nuclear one** (read, [`warheads.lua`][r-bmp-war]). It had 13 releases in
its first ten days (read).

The warheads are a table local to its own files, and a projectile is made for each missile and
warhead pair (read, [`projectiles_and_trails.lua`][r-bmp-proj]). Its remote interface `bmp` offers a
strike, not a way to add a warhead (read, [`control.lua`][r-bmp-ctl]). So this needs either the
author to open that table, or our copying its generated projectiles, which would break often at this
pace (inferred). **Asking the author first is the cheap step.** It may be worth waiting to see
whether the mod lasts.

### 8. Advanced Artillery Remotes Continued

Its cluster remote spreads shells over the nests in an area. To space them it takes the largest
`area` radius found in any shell of the ammo category, and uses it for all of them. Its own comments
say this goes wrong with atomic artillery mods (read, [`remotes.lua`][r-aar]).

Ours are in the category `artillery-shell`. Their detonation, however, is the projectile's
`final_action` (`warheads-refreshed/prototypes/warhead-sanitise.lua`), and the remote reads only
`attack_result`, which the API keeps apart from `final_attack_result` (read). So it should not see
our blast at all, and space 15 kt shells as closely as ordinary ones, several to one nest
(inferred). It has a map setting, `aar-damage-radius-overrides`, that sets the radius by hand (read,
[`settings.lua`][r-aar-set]), but one radius for the whole category, ordinary shells included. An
integration would give our shells a radius each. That needs a change on its side, or an ammo
category of our own.

### 9. Orbital Ion Cannon

The most downloaded weapon mod nobody here has integrated. A satellite weapon fires a projectile
named `crosshairs`, whose trigger effects do damage and make explosions (read,
[`entities.lua`][r-kux]). Our blasts start from a `script` trigger effect named, for example,
"Atomic Weapon hit 1kt" (`on_script_trigger_effect` in `true-nukes-refreshed/control.lua`) (read).
Adding one to that projectile, behind a setting, would give the strike our blast wave (inferred). A
warhead-carrying variant with its own targeter is more work. The fit is weaker than its rank by
downloads suggests: an ion cannon is not a nuke, and it is already strong. The licence, CC BY-NC-ND
4.0, forbids shipping changed copies of its files (read).

### 10. SA-T1 Atomic Tank and Mammoth MK3

Two tanks by one author with a separate chamber for a "T1-Atom" round, besides one for standard
rounds (read, [portal][p-sat]). An integration makes that chamber take our warheads, so it uses our
blast and not a second kind of nuke. No public repository is listed, so the ammo names are unknown.
The licence lets code be reused with credit and restricts the art (read).

## MushroomCloud remakes

Two remakes have a 2.1 release. Neither lists a public repository, so their code could not be read
and this rests on their descriptions and changelogs. MushroomCloud itself stops at 1.1.

| Mod | Downloads, 2026-12-23 | Clash with the effect built in here |
|---|---|---|
| [Mushroom Cloud 2][p-mc2] | 1,097 | Probably none that stops the game, and probably no effect on our blasts |
| [Mushroom Cloud (No Radiation)][p-mcnr] | 844 | Not known; shared sprite and sound names may overwrite ours |

- **Mushroom Cloud 2** replaces the look of nukes in a fixed list of supported mods, in the
  final-fixes stage, and keeps their other effects (read, its changelog for 1.1.31 and 1.1.34). True
  Nukes is not on the list, and it says it will not support Stopgap Nukes because that mod bundles
  its own MushroomCloud (read). Ours does the same. It should therefore pass our blasts by, or at
  worst change one item it knows by its vanilla name (inferred).
- **Mushroom Cloud (No Radiation)** is the 1.0.17 original with radiation removed and moved to 2.1
  (read, its changelog). Our `true-nukes-refreshed/MushroomCloudInBuilt/` comes from that same
  original, so names such as `uranium-explosion-LUQ` may exist in both. Two mods defining one name
  of one type is not an error in Factorio: the one that loads last wins (inferred). The radiation
  cloud was `mc-radiation-cloud` there and is `radiation-cloud` here, so at least some names were
  changed (read).
- The README says the original's effects are overridden and that it may overwrite some of our
  changes. That was written about 1.1 and is not checked on 2.1.

MushroomCloud is out of scope on the map, so the useful outcome is one load with each remake, to
settle whether the README's claim still holds.

## Other mods that clash

These are not integration candidates. They change the same things as ours.

- **[True Nukes Continued Continued][p-tncc]** (245) **and
  [Warheads Continued Continued][p-wcc]** (286), both released for 2.1 on 2026-10-28 by Drake4273.
  They are another port of Continued to 2.1 (inferred from the name, the changelog and the
  dependencies, which match). Our `info.json` files exclude the Continued mods but not these two
  (read), and they exclude nothing of ours (read). Loading both sets would define the same warheads
  and tiles twice (inferred).
- **[Stopgap Nukes Expansion][p-stop]** (5,008) carries a copy of the same MushroomCloud files. It
  also answers the same trigger names, "Thermobaric Weapon hit medium" and "Thermobaric Weapon hit
  large" (read, [`control.lua`][r-stop] at a commit older than the 2.1 release). With both mods, one
  thermobaric hit should set off two blasts (inferred). Both define `neutron-reflector` too (read).
- **[Factorio+][p-fplus]** (35,353) defines `atomic-bomb` and its recipe again, and has nuclear
  shotgun, magazine and cannon ammo of its own (read, [`ammo.lua`][r-fplus] and its description).
  Which `atomic-bomb` wins depends on load order (inferred).
- **[Nuclear Scorch Decay][p-decay]** (2,697) and **[Grass Grows][p-grass]** (88) heal scorched
  ground (read). They would compete with our crater tiles and their water (inferred).

## Considered and left out

| Mod | Downloads, 2026-12-23 | Why not |
|---|---|---|
| [Pyanodon's Alternative Energy][p-py] and its set | 96,002 | Replaces uranium with its own `u-235` and rebuilds the tech tree: large work. Needs base 2.1.25, above our pin |
| [Helicopter Revival][p-heli] | 106,908 | Its guns take `bullet` and `rocket` ammo, so our rockets should fit already |
| [Spidertron Extended][p-spidex] | 79,847 | Its launchers copy the vanilla ones, so our rockets should fit already |
| [Lex's Aircraft][p-lex] | 75,488 | Armed aircraft, but no public source; probably vanilla ammo. Check it with the bombers |
| [Aircraft Realism][p-realism] | 70,774 | Adds no weapon. Matters only through the bombers |
| [AAI Chaingunner][p-chain] and the other AAI vehicles | 183,191 | Gun-turret weapons on tracks; nothing to add. Ironclad is already integrated |
| [Modular Turrets][p-modt] | 55,224 | New turrets with no public source, so their ammo is unknown |
| [Napalm Artillery][p-napalm] | 34,302 | Its own shell beside ours; nothing to join |
| [More Ammo][p-more] | 34,362 | New bullets, which take no warhead |
| [Tarantulator][p-taran] | 29,872 | Its own ammo is a railgun shell that hits along a line; no place for a warhead |
| [King Jo's Baneblade][p-bane] | 27,496 | Its big gun fires through a script from the tank's inventory, not as normal ammo |
| [Armoured Biters][p-armb], [Frost][p-frost], [Explosive][p-expl] and [Toxic Biters][p-toxic] | 224,302; 112,112; 100,644; 63,510 | Our blast damages every entity by type. Only the corpse left behind may differ (`corpseMap` in `true-nukes-refreshed/control.lua`) |
| [Rampant, fixed][p-ramp], [Enemy Race Manager][p-erm], [Big-Monsters][p-big] | 67,512; 29,337; 39,644 | Same reason. Worth a balance look, not an integration |
| [Muluna][p-muluna], [Moshine][p-moshine], [Castra Prime][p-castra] | 67,430; 70,282; 14,108 | Any need comes from how blasts choose a planet's behaviour, which #181 decides first |
| [Alien Biomes][p-alien] | 719,316 | Terrain only. `waterDepths` treats unknown tiles as flat ground, which suits it, except perhaps its shallow water |
| [Combat Mechanics Overhaul][p-cmo] | 351,240 | Changes what projectiles hit. A compatibility check, with nothing to add |
| [Simple Ballistic Missiles][p-sbm] | 92 | Loads other mods' warheads itself, so support is best added there. Very small |
| [Bluetonium][p-blue], [Plutonium Breeding][p-pubr] | 3,898; 1,907 | Appear to be successors of Nuclear Fuel, see below |
| [Snip's Light Artillery][p-snip], [Rampant Arsenal (Fork)][p-raf], [Aircraft][p-air], [Atomic Overhaul][p-ao] | 5,608; 32,363; 74,100; 8,210 | Already integrated by an ancestor, or a successor named on the map |

The reasons about ammo and damage for the helicopters, the spidertrons, the Tarantulator, the
Armoured Biters and Pyanodon's mods were read in public code, and what follows from them is
inferred. The rest rest on our own code and the portal pages. King Jo's Nuclear Mine, Atomic
Artillery Shells, Simple Atomic Artillery, Hydrogen Bomb and Final Atomic Bomb only add nukes that
ours already cover.

**Successors of Nuclear Fuel.** The map says a 2.1 successor was found, `nuclear-fuel-21`, with 17
downloads. Two larger mods also seem to meet the map's rule: Plutonium Breeding "was created as an
update of" Nuclear Fuel, and Bluetonium "is based on" it (read, their portal pages). That is for the
ticket that approves the fetched mods, #175.

## Not checked

- Whether any of these mods loads with ours, and every clash marked inferred.
- The code of the mods with no public repository: the King Jo and SacredAnarchy mods, Lex's
  Aircraft, Modular Turrets, both MushroomCloud remakes and the Continued Continued mods.
- Whether each public repository matches its portal release. Stopgap Nukes' does not: its last
  commit is from February 2026. Factorio+'s is from September.
- How many people play each mod on 2.1. The portal gives no such number.

[p-list]: https://mods.factorio.com/api/mods?page_size=max&version=2.1
[p-bigart]: https://mods.factorio.com/mod/bigger-artillery
[p-bigartb]: https://mods.factorio.com/mod/bigger-artillery-balanced
[p-vtk]: https://mods.factorio.com/mod/vtk-cannon-turret
[p-k2so]: https://mods.factorio.com/mod/Krastorio2-spaced-out
[p-cerys]: https://mods.factorio.com/mod/Cerys-Moon-of-Fulgora
[p-maraxsis]: https://mods.factorio.com/mod/maraxsis
[p-b2]: https://mods.factorio.com/mod/kj_b2
[p-b17]: https://mods.factorio.com/mod/kj_b17
[p-b29]: https://mods.factorio.com/mod/kj_b29
[p-bmp]: https://mods.factorio.com/mod/ballistic-missile-program
[p-aar]: https://mods.factorio.com/mod/AdvancedArtilleryRemotesContinued
[p-kux]: https://mods.factorio.com/mod/Kux-OrbitalIonCannon
[p-sat]: https://mods.factorio.com/mod/SA-AtomicTank
[p-mammoth]: https://mods.factorio.com/mod/Mammoth-MK3
[p-realism]: https://mods.factorio.com/mod/AircraftRealism
[p-mc2]: https://mods.factorio.com/mod/MushroomCloud2/changelog
[p-mcnr]: https://mods.factorio.com/mod/mushroom-cloud-no-rads/changelog
[p-tncc]: https://mods.factorio.com/mod/True-Nukes_Continued_Continued
[p-wcc]: https://mods.factorio.com/mod/Warheads_Continued_Continued
[p-stop]: https://mods.factorio.com/mod/StopgapNukes
[p-fplus]: https://mods.factorio.com/mod/factorioplus
[p-decay]: https://mods.factorio.com/mod/nuclear-scorch-decay
[p-grass]: https://mods.factorio.com/mod/grass-grows
[p-py]: https://mods.factorio.com/mod/pyalternativeenergy
[p-heli]: https://mods.factorio.com/mod/HelicopterRevival
[p-spidex]: https://mods.factorio.com/mod/spidertron-extended
[p-lex]: https://mods.factorio.com/mod/lex-aircraft
[p-chain]: https://mods.factorio.com/mod/aai-vehicles-chaingunner
[p-modt]: https://mods.factorio.com/mod/scattergun_turret
[p-napalm]: https://mods.factorio.com/mod/NapalmArtillery
[p-more]: https://mods.factorio.com/mod/More_Ammo
[p-taran]: https://mods.factorio.com/mod/tarantulator
[p-bane]: https://mods.factorio.com/mod/kj_40kbaneblade
[p-armb]: https://mods.factorio.com/mod/ArmouredBiters
[p-frost]: https://mods.factorio.com/mod/Cold_biters
[p-expl]: https://mods.factorio.com/mod/Explosive_biters
[p-toxic]: https://mods.factorio.com/mod/Toxic_biters
[p-ramp]: https://mods.factorio.com/mod/RampantFixed
[p-erm]: https://mods.factorio.com/mod/enemyracemanager
[p-big]: https://mods.factorio.com/mod/Big-Monsters
[p-muluna]: https://mods.factorio.com/mod/planet-muluna
[p-moshine]: https://mods.factorio.com/mod/Moshine
[p-castra]: https://mods.factorio.com/mod/castra-prime
[p-alien]: https://mods.factorio.com/mod/alien-biomes
[p-cmo]: https://mods.factorio.com/mod/combat-mechanics-overhaul
[p-sbm]: https://mods.factorio.com/mod/simple-ballistic-missiles
[p-blue]: https://mods.factorio.com/mod/Bluetonium
[p-pubr]: https://mods.factorio.com/mod/PlutoniumBreeding
[p-snip]: https://mods.factorio.com/mod/snip-light-artillery
[p-raf]: https://mods.factorio.com/mod/RampantArsenalFork
[p-air]: https://mods.factorio.com/mod/Aircraft-space-age
[p-ao]: https://mods.factorio.com/mod/Atomic_Overhaul
[r-bigart]: https://github.com/marvint24/bigger-artillery/blob/22b1c8d791d530ab623c08366ca83624c488a74b/bigger-artillery_VERSION/data/bertha.lua
[r-bigart-set]: https://github.com/marvint24/bigger-artillery/blob/22b1c8d791d530ab623c08366ca83624c488a74b/bigger-artillery_VERSION/settings.lua
[r-vtk-data]: https://github.com/VortiK/vtk-cannon-turret/blob/f652cc42d2c77d98b2c7c6d446e1af579b60210f/data.lua
[r-vtk-turret]: https://github.com/VortiK/vtk-cannon-turret/blob/f652cc42d2c77d98b2c7c6d446e1af579b60210f/prototypes/cannon-turret.lua
[r-vtk-ammo]: https://github.com/VortiK/vtk-cannon-turret/blob/f652cc42d2c77d98b2c7c6d446e1af579b60210f/prototypes/cannon-turret-ammo.lua
[r-k2so]: https://github.com/Polka37/Krastorio2-Spaced-Out/tree/3aed3abf67f59ea3ab5aa76b009ff5b8f13a6b86
[r-cerys]: https://github.com/danielmartin0/Cerys-Moon-of-Fulgora/blob/2e728743db87512ed124b556988f4614fcf52209/prototypes/recipe/recipe.lua
[r-cerys-pe]: https://github.com/danielmartin0/Cerys-Moon-of-Fulgora/blob/2e728743db87512ed124b556988f4614fcf52209/compat/plutonium-energy.lua
[r-mar-nukes]: https://github.com/FluidNatalie/maraxsis/blob/ece6b223f3125926dfb486401433ac692d262f83/scripts/nukes.lua
[r-mar-eff]: https://github.com/FluidNatalie/maraxsis/blob/ece6b223f3125926dfb486401433ac692d262f83/prototypes/nuke-effects.lua
[r-mar-sub]: https://github.com/FluidNatalie/maraxsis/blob/ece6b223f3125926dfb486401433ac692d262f83/prototypes/entity/submarine.lua
[r-bmp-war]: https://github.com/Weroxin/ballistic-missile-program/blob/ee0fcbb034d997c86e443eaf35a1f797ef9aa338/ballistic-missile-program/warheads.lua
[r-bmp-proj]: https://github.com/Weroxin/ballistic-missile-program/blob/ee0fcbb034d997c86e443eaf35a1f797ef9aa338/ballistic-missile-program/prototypes/entities/projectiles_and_trails.lua
[r-bmp-ctl]: https://github.com/Weroxin/ballistic-missile-program/blob/ee0fcbb034d997c86e443eaf35a1f797ef9aa338/ballistic-missile-program/control.lua
[r-aar]: https://github.com/azaghal/Factorio-AdvancedArtilleryRemotesContinued/blob/e984da14c643b2cde12543fec3cda6ff6304c4dd/scripts/remotes.lua
[r-aar-set]: https://github.com/azaghal/Factorio-AdvancedArtilleryRemotesContinued/blob/e984da14c643b2cde12543fec3cda6ff6304c4dd/settings.lua
[r-kux]: https://github.com/kuxynator/Kux-OrbitalIonCannon/blob/403723996d17536fce932f91b4548557ad64b4d7/src/prototypes/entities.lua
[r-stop]: https://github.com/Xeraster/StopgapNukes/blob/7d65f8dc86a2e1affb9200afa8ac9c5ddb90aad3/control.lua
[r-fplus]: https://github.com/FishyB/FactorioPlus/blob/153da228f8f5d1e183e0f81340ddb02962810791/ammo.lua
