# What happens in the mods with Quality enabled

For #171, on the map #170. Quality and Recycler are on, Space Age is off.

## The answer

- **The set loads**, but **a warhead of any quality above normal crashes the game in a test site**.
  This is the one breakage found.
- **Quality does nothing to the blast.** The scripted wave and the crater are the same for a
  legendary shell. Only the small damage the engine itself deals grows, 2.5 times at legendary, and
  the one part of that which matters is the radiation clouds: 20 a hit becomes 50.
- **The script can learn the shell's quality.** `on_script_trigger_effect` carries it in
  `event.quality`, right in every case tried, and nothing reads it.
- **Two recipe families behave unlike vanilla.** Three of our centrifuge recipes hand back most of
  their input and still take quality modules, which vanilla refuses for kovarex. And with quality
  productivity modules, `advanced-californium-processing` returns more of everything than it uses.
- **The recycler takes our items, except the two test sites**, which it refuses. No recycling loop
  gains material by itself.

Nothing here is chosen: the options under the findings are for Truls.

## How it was checked

- **Date:** 2026-12-23. **Tree:** `main` at `4e2c591`, unchanged. **Game:** the zip install,
  `Version: 2.1.24 (build 87808, win64, full)`, headless, in the shared load harness's own
  directories, with `-With quality`, which enables `quality` and `recycler` 2.1.24 and nothing else.
  Startup settings were at their defaults.
- **Runs:** one load that creates a map, one data dump with Quality and one without, and a throwaway
  probe mod run under `--test-scenario`. The probe, its runner and the dump script are at the end.
- **Marks:** *measured* is a run or a dump; *read* names its source; *inferred* follows from those
  and was not seen. API pages are those of build 2.1.24.
- **Not covered:** Space Age (#180), the optional integrations, anything drawn or heard, and the
  windowed probes. Each ammo case was fired once in each of two sets of runs.

| # | Finding | Kind |
|---|---|---|
| 1 | The set loads; every item, building and recipe takes a quality | works |
| 2 | A quality warhead in a test site crashes the game | **breakage** |
| 3 | Shell quality leaves the blast and the crater as they are | gap |
| 4 | Engine damage and radiation do grow with shell quality | design choice |
| 5 | Three recipes that return their input take quality modules | gap |
| 6 | Quality productivity modules make a recipe that gains everything | gap, near breakage |
| 7 | The recycler refuses both test sites | gap |
| 8 | Recycling gives back a quarter, and no loop gains by it | works |
| 9 | A quality test site is tougher and counts down faster | design choice |
| 10 | Fire shield quality does nothing for what the mod uses it for | gap |
| 11 | A quality car can take an extra fire hit from thermobarics | gap |
| 12 | Ghosts, replaced entities, test counts, achievements | works, but for finding 2 |

## Findings

### 1. The set loads, and everything takes a quality

- The load exits 0, writes its save and logs no error or warning. **Measured.**
- Quality has no list of variants: any item stack carries a quality beside its name
  ([`ItemWithQualityID`](https://lua-api.factorio.com/2.1.24/concepts/ItemWithQualityID.html)).
  **Read.** Legendary warheads, shells, rockets, magazines, land mines and test sites were all
  accepted where they were put. **Measured.**
- The dump holds 163 recipes of ours. None sets `allow_quality` to false, and the default is true
  ([`RecipePrototype`](https://lua-api.factorio.com/2.1.24/prototypes/RecipePrototype.html)), so
  a quality module works in every one whose machine has module slots. **Measured** in the dump, and
  in the centrifuge for three. The test sites have no module slots, so a `detonation-*` recipe
  never rolls a quality; its quality is that of the warhead put in. **Measured.**
- Quality adds 130 recycling recipes for our items and changes no other prototype of ours.
  **Measured**, by comparing the two dumps.

### 2. Breakage: a quality warhead in a test site crashes the game

A legendary `TN-warhead-20--1` goes into a normal `nuclear-test-site`, the site counts down its
20 s, and then the game stops. **Measured**; a legendary `TN-warhead-big--1` in a
`fusion-test-site` set to the legendary `detonation-atomic-2-stage-15kt-1` stops it the same way.

```
The mod True Nukes Refreshed (0.3.37) caused a non-recoverable error.
Error while running event true-nukes-refreshed::on_tick (ID 0)
attempt to concatenate local 'result' (a nil value)
  in function 'nukeBuildingDetonate'
  in function 'checkBuildings'
```

- **Why:** `nukeBuildingDetonate` in `true-nukes-refreshed/scripts/building-system.lua` looks for
  the detonation item by name alone. `LuaInventory.get_item_count` given a string counts normal
  quality only ([`ItemWithQualityID`](https://lua-api.factorio.com/2.1.24/concepts/ItemWithQualityID.html)),
  so it finds none, and the name it builds the projectile from stays nil. **Read.**
- **Reach:** any quality above normal, and only uncommon is needed. An assembler with quality
  modules making warheads yields them. The site takes such a warhead without a word. **Inferred**
  for the qualities between; only legendary was run.
- **After the crash:** a save made during the countdown should crash each time it is played on,
  unless the site is emptied or mined first. **Inferred.**
- **What it costs besides:** the test is not counted and its achievement not given, as the code for
  both comes after the match. **Read.**
- **What a fix can use:** `building.get_recipe()` returns the quality as its second value, which
  was `legendary` here, and `create_entity` with `quality = "legendary"` gave a util projectile
  whose blast reported `legendary`. **Measured.** So the site can pass the quality on or drop it.
- A normal warhead works in a normal and in a legendary site, and the test is counted.
  **Measured.**

### 3. Gap: the blast ignores the shell's quality

Fired normal and legendary, on a lab-tile surface each. "Wave" is the entry the mod then adds to
`storage.blastWaves`: its largest radius, starting radius and starting damage. **Measured.**

| Shell, and what fired it | `event.quality` | Wave, both qualities | Crater tiles, normal / legendary |
|---|---|---|---|
| `rounds-magazine-atomic-0_5t`, gun turret | right | 75, 3, 5000 | 29 / 29 |
| `shotgun-shell-slug-atomic-2t`, gun turret | right | 125, 5, 5000 | 81 / 81 |
| `small-rocket-atomic-2t`, character | right | 125, 5, 5000 | 81 / 81 |
| `land-mine-atomic-2t`, placed | right | 125, 5, 5000 | 75 / 78 |
| `artillery-shell-atomic-20t`, artillery turret | right | 500, 20, 5000 | 468 / 463 |
| `artillery-shell-thermobaric-2`, artillery turret | right | 80, 6, 600 | none |

- The small crater differences are chance: a normal 20 t shell gave 463, 468, 470 and 462 over the
  two sets, a legendary one 469 and 463.
- **What the script can learn.** `event.quality` is the quality of the shell, not of the weapon: a
  legendary turret firing a normal shell reports `normal`. **Measured.** Without the Quality mod it
  is still there, as `normal`. **Measured** for the 20 t util projectile. The
  [event's page](https://lua-api.factorio.com/2.1.24/events.html#on_script_trigger_effect) marks the
  field optional. The weapon's own quality is `event.source_entity.quality`, where there is a
  source: a rocket fired by a character with no player, a land mine and a test site gave none.
- **What does not carry it.** The handler in `true-nukes-refreshed/control.lua` picks fixed numbers
  by `effect_id` and never reads `event.quality`. Neither `storage.blastWaves` nor
  `storage.optimisedNukes` has a place for it, and the remote functions `atomicWeaponHit` and
  `thermobaricWeaponHit` take no such argument. **Read.**
- **Range is the weapon's.** At a target 24 tiles off, past a gun turret's 18, a legendary magazine
  in a normal turret did not fire and a normal magazine in a legendary turret did. **Measured.**
  `QualityPrototype.range_multiplier` applies to attack parameters
  ([page](https://lua-api.factorio.com/2.1.24/prototypes/QualityPrototype.html)). **Read.**

Options: leave the blast alone and say so in the description; scale the wave's damage; scale its
radius; or scale the crater too. Damage costs nothing to run. A larger radius means more chunks and
entities handled, and `load_r`, the area generated beforehand, is a fixed number beside each radius
and would need to follow. **Inferred.**

### 4. Design choice: the engine's own damage does grow

Beside the script event, each explosion in
`true-nukes-refreshed/prototypes/nukes/data-nuke-explosions.lua` deals some damage through the
engine, which multiplies it by the shell's quality. What one target near the blast took, a hit.
**Measured.**

| Damage | Normal | Legendary |
|---|---|---|
| Radiation cloud, `dangerous-radiation-cloud` (poison) | 20 | 50 |
| Flash (fire) | 0.1 | 0.25 |
| Shock (impact) | 2 | 5 |
| `thermobaric-wave-fire`, a tick | 2.167 | 2.167 |
| Thermobaric wave, from the script | 100 | 100 |

The number of clouds was the same, 300 for 20 t. So today a legendary nuke differs from a normal one
by its fallout, which also harms the player's own side for as long as the clouds last. Whether that
is wanted alone, beside a scaled blast or not at all is a choice. Nothing tells the player of it.

### 5. Gap: three recipes that return their input take quality modules

Vanilla sets `allow_quality = false` on `kovarex-enrichment-process`, with the comment "catalyst
would be also bumped on quality" (2.1.24 `data/base/prototypes/recipe.lua`). **Read.** Ours do not:

| Recipe | U-235 in, out | Legendary quality module 3s taken | U-235 out above normal, a craft |
|---|---|---|---|
| `kovarex-enrichment-process` (vanilla) | 40, 41 | 0 of 2 | 0 |
| `advanced-kovarex-enrichment-process` | 20, 21 | 2 of 2 | 2.31 and 2.73 |
| `californium-processing` | 10, 9 | 2 of 2 | 1.19 and 1.09 |
| `advanced-californium-processing` | 5, 4 | 2 of 2 | 0.48 and 0.49 |

**Measured**, over 1000 crafts of normal ingredients, in two runs. One craft in eight lifts its
whole output a quality or more. In advanced kovarex that is all 21 uranium-235 at once, while the
other crafts lose none, so it turns uranium-235 into higher qualities for uranium-238 and neutron
reflectors alone. **Inferred.** The reflectors in the two advanced recipes, 2 in and 1.6 out on
average, are lifted the same way.

Options: leave it; set `allow_quality = false` on the three; or set `affected_by_quality = false` on
the returned products alone, which keeps modules useful for californium
([`ItemProductPrototype`](https://lua-api.factorio.com/2.1.24/types/ItemProductPrototype.html)).
None of our other recipes returns one of its ingredients. **Measured**, in the dump.

### 6. Gap, near breakage: quality productivity modules gain everything

The same three recipes take productivity, and it multiplies the returned input too, since none
sets `ignored_by_productivity`. That much is Truls's ruling on #114 for advanced kovarex, "Allow, as
1.1 did", made without Quality in view. What comes out for one craft's ingredients, with two
modules in the centrifuge, over 1000 finished crafts. **Measured.**

| Recipe | In | Out, normal prod. 3 | Out, legendary prod. 3 |
|---|---|---|---|
| `advanced-californium-processing` | U5 5, R 2 | U5 4.79, R 1.9, U8 1.2, Cf 1.2 | **U5 5.99, R 2.4**, U8 1.5, Cf 1.5 |
| `californium-processing` | U5 10, U8 1 | U5 10.78, Cf 1.2 | U5 13.47, Cf 1.5 |
| `advanced-kovarex-enrichment-process` | U5 20, U8 5, R 2 | U5 25.15, U8 2.4, R 1.9 | U5 31.44, U8 3.0, R 2.4 |
| `kovarex-enrichment-process` (vanilla) | U5 40, U8 5 | U5 41.15, U8 2.0 | U5 41.44, U8 2.0 |

U5 is uranium-235, U8 uranium-238, R neutron reflectors and Cf californium.

- **`advanced-californium-processing` then makes uranium, californium and reflectors from nothing
  but power**, over and over. The line is 25 % productivity. Two normal modules give 20 %, so the
  base game cannot reach it; two uncommon ones give 26 % and gave 5.03 uranium-235 and 2.0
  reflectors. **Measured.** The spare reflectors can be recycled into low density structure,
  plastic, iron and sulfur. **Inferred.**
- The other two already gain uranium-235 with normal modules, using up uranium-238. Quality makes
  that larger, not new.

Options: leave it; set `ignored_by_productivity` on the returned input, as vanilla kovarex does, on
one, two or all three, which for advanced kovarex reopens #114's ruling; or cap
`maximum_productivity` below 0.25 on the one.

### 7. Gap: the recycler refuses both test sites

`nuclear-test-site` and `fusion-test-site` have no recycling recipe, and a recycler takes neither,
normal or legendary. **Measured.** The recycler mod builds its recipes in its `data-updates.lua`,
and ours are defined in `data-nukes-buildings.lua`, which `true-nukes-refreshed/data-updates.lua`
loads later. **Measured** in the load order in the log. Everything else of ours exists by then, the
warheads and shells because `warheads-refreshed` happens to load before `recycler`.

This matters with Quality because recycling is how a player turns spare normal items into better
ones. The 36 `detonation-*` items lack a recycling recipe for the same reason, which is harmless, as
no player holds one. The six `test-pack-*` items have one that returns the pack itself a quarter of
the time, just as harmless.

Options: leave it, or define the two items and recipes earlier, in the data stage. The
`detonation-*` recipes would have to stay late, or be marked `auto_recycle = false`, or the recycler
would get a recipe for each of them.

### 8. Recycling gives back a quarter, and no loop gains by it

- 120 of our items recycle into a quarter of their ingredients: a 20 t warhead gives on average
  7.5 of its 30 uranium-235, and an `atomic-bomb` a quarter of a warhead and of the rest. Four
  others have a recipe that gives several items, or none, and return themselves a quarter of the
  time: `californium`, `tritium-canister` and the two used-up breeder cells. **Measured**, in the
  dump.
- For every item of ours, each recipe that makes it was set against what recycling it returns. No
  ingredient comes back above a quarter of what the recipe used, but for `neutron-reflector` made as
  a by-product of the two advanced recipes of finding 6 or of `advanced-tritium-extraction`, whose
  ingredients are other things. **Measured**, in the dump.
- Productivity does not tip it: the recipes that take productivity and recycle into their
  ingredients are `FOGBANK`, `neutron-reflector` and the two breeder cells. Four legendary modules
  in an assembling machine 3 give 100 %, so twice a quarter comes back, a half. The default cap of
  +300 % on a recipe would only break even. **Inferred.**

### 9. Design choice: a quality test site

A legendary `nuclear-test-site` has 12500 health instead of 5000 and a crafting speed of 2.5, so its
20 s countdown is 8 s. **Measured.** The blast is the same. There is less time to get away, and
less for the map to load ahead: `checkBuildings` asks for chunks while progress is under 1 %, which
even the shortest recipe, 10 s, still meets for a tick or more at that speed. **Inferred.**
`crafting_speed_quality_multiplier` on the two prototypes could hold the speed at 1
([`CraftingMachinePrototype`](https://lua-api.factorio.com/2.1.24/prototypes/CraftingMachinePrototype.html)).
**Read.**

### 10. Gap: the fire shield

`fire-shield-equipment` stores 2 MJ at every quality; only its shield points grow, from 1 to 2.5.
**Measured.** The mod never uses those points: it takes 0.5 MJ for a thermobaric wave
(`fire_damage_entity` in `true-nukes-refreshed/scripts/blast-system.lua`) and 1 MJ for a nuclear
flash (`true-nukes-refreshed/scripts/thermal-system.lua`). **Read.** So a full legendary shield
stops no more fires than a normal one. How fast it refills by quality was not measured.

### 11. Gap: a quality car can take an extra fire hit

`fire_damage_entity` gives a car of 1000 health or more a further 80 fire damage, a mark of a heavy
vehicle. It reads the health with quality, so a legendary car, at 1125, counts as heavy: in the same
thermobaric wave it took the 80 and a normal car, at 450, did not. **Measured.** It is a small loss,
as the legendary car still ends with far more health. Vehicles with a grid or between those numbers
follow the same rule. **Inferred.**

### 12. What keeps its quality

- **Buildings hit by a blast** live or die by their real, higher health: at 60 tiles from a 20 t
  blast the normal assembler died and the legendary one lived. Where one dies, the ghost keeps its
  quality. **Measured.**
- **Entities the scripts replace** are trees, enemies and their corpses, through `corpseMap` in
  `true-nukes-refreshed/control.lua`. None is a player's building. **Read.**
- **Tile ghosts** that `true-nukes-refreshed/scripts/water-system.lua` makes again lose nothing: a
  tile ghost asked for as legendary was made normal. **Measured.**
- **Test counts** go by warhead name, with no quality, and a quality warhead would count the same
  once finding 2 is fixed. **Read.** Test packs never reach the player: the site's output is
  cleared as it detonates. **Read.**
- **Achievements** compare item and recipe names, so `lose-nuke` and `stop-1Gt` work for a quality
  warhead. **Read.** Those given for a detonation are cut off by finding 2.

## Unsettled

- Whether advanced kovarex can be run all the way to legendary at a worthwhile rate; only its first
  step was measured.
- Whether quality changes how fast a fire shield refills.
- How the item descriptions read with Quality on, which needs a run with graphics.
- All of it with Space Age, whose machines take more modules (#180).

## The probe

Three throwaway pieces, none committed to the mods. With the checkout at `4e2c591` and its submodule
initialised, each probe is one run, and `<name>` is a key of `tests` in `control.lua`:

```
pwsh -NoProfile -File run.ps1 -Root <checkout> -Tag <name> -With quality -Probe <name> -ProbeDir <folder>/q171-probe
pwsh -NoProfile -File run.ps1 -Root <checkout> -Tag util0 -Probe util -ProbeDir <folder>/q171-probe
pwsh -NoProfile -File run.ps1 -Root <checkout> -Tag qual -With quality -Load -Dump
pwsh -NoProfile -File run.ps1 -Root <checkout> -Tag base -Dump
python -I -X utf8 an.py
```

`site_legwar` and `fusion_legwar` are the two that exit 1, with finding 2's error. `q171-probe` also
holds an empty `scenarios/p/control.lua` and an `info.json` that depends on `base`,
`true-nukes-refreshed`, `warheads-refreshed` and `? quality`.

### `control.lua`

```lua
local function say(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
  print("PROBE " .. table.concat(parts, " "))
end
local function qname(e) return e and (e.valid and (e.name .. "/" .. e.quality.name) or "invalid") or "nil" end
local cases, tests = {}, {}  -- cases: surface index to case
local function lab(name, chunks)
  local s = game.create_surface(name)
  s.generate_with_lab_tiles = true
  s.request_to_generate_chunks({0, 0}, chunks or 6)
  s.force_generate_chunk_requests()
  return s
end
local function case(name, s, dummy_x)
  local c = {name = name, surface = s, hist = {}, hits = 0}
  cases[s.index] = c
  if dummy_x then
    c.dummy = s.create_entity{name = "q-dummy", position = {dummy_x, 0}, force = "enemy"}
  end
  return c
end

-- ammo: each kind fired normal and legendary, on a surface of its own. The target is at x = tx.
tests.ammo = function()
  local list = {
    {"gun-turret", "normal", "shotgun-shell-slug-atomic-2t", "normal", 14},
    {"gun-turret", "normal", "shotgun-shell-slug-atomic-2t", "legendary", 14},
    {"gun-turret", "legendary", "shotgun-shell-slug-atomic-2t", "normal", 14},
    {"gun-turret", "normal", "rounds-magazine-atomic-0_5t", "normal", 14},
    {"gun-turret", "normal", "rounds-magazine-atomic-0_5t", "legendary", 14},
    {"artillery-turret", "normal", "artillery-shell-atomic-20t", "normal", 100},
    {"artillery-turret", "normal", "artillery-shell-atomic-20t", "legendary", 100},
    {"artillery-turret", "legendary", "artillery-shell-atomic-20t", "normal", 100},
    {"artillery-turret", "normal", "artillery-shell-thermobaric-2", "normal", 100},
    {"artillery-turret", "normal", "artillery-shell-thermobaric-2", "legendary", 100},
    {"character", "normal", "small-rocket-atomic-2t", "normal", 25},
    {"character", "normal", "small-rocket-atomic-2t", "legendary", 25},
    {"land-mine", "normal", "land-mine-atomic-2t", "normal", 0},
    {"land-mine", "normal", "land-mine-atomic-2t", "legendary", 0},
  }
  local steps = {}
  steps[1] = function()
    for i, l in pairs(list) do
      local s = lab("s" .. i, l[1] == "artillery-turret" and 9 or 4)
      local tx = l[5]
      local c = case(l[1] .. "/" .. l[2] .. " " .. l[3] .. "/" .. l[4], s, tx + 45)
      if l[1] == "gun-turret" then
        local t = s.create_entity{name = l[1], position = {0, 0}, force = "player", quality = l[2]}
        say("insert", c.name, t.insert{name = l[3], quality = l[4], count = 1})
        s.create_entity{name = "small-worm-turret", position = {tx, 0}, force = "enemy"}
      elseif l[1] == "artillery-turret" then
        local t = s.create_entity{name = l[1], position = {0, 0}, force = "player", quality = l[2]}
        say("insert", c.name, t.insert{name = l[3], quality = l[4], count = 1})
        game.forces.player.chart(s, {{-200, -200}, {300, 200}})
        s.create_entity{name = "artillery-flare", position = {tx, 0}, force = "player", movement = {0, 0}, height = 0,
          vertical_speed = 0, frame_speed = 0}
      elseif l[1] == "character" then
        local t = s.create_entity{name = "character", position = {0, 0}, force = "player"}
        t.insert{name = "rocket-launcher", count = 1}
        say("insert", c.name, t.insert{name = l[3], quality = l[4], count = 1})
        c.char = t
        s.create_entity{name = "small-worm-turret", position = {tx, 0}, force = "enemy"}
      else
        local m = s.create_entity{name = l[3], position = {0, 0}, force = "player", quality = l[4]}
        c.mine = m
        say("mine", qname(m), "health", m.health)
      end
    end
  end
  local function shoot()
    for _, c in pairs(cases) do
      if c.char and c.char.valid and c.hits == 0 then
        c.char.shooting_state = {state = defines.shooting.shooting_selected, position = {25, 0}}
      end
      if c.mine and c.mine.valid and not c.biter then
        c.biter = c.surface.create_entity{name = "small-biter", position = {1, 0}, force = "enemy"}
      end
    end
  end
  steps[200] = shoot
  steps[230] = shoot
  steps[260] = shoot
  steps[3000] = function()
    for _, c in pairs(cases) do
      local h = {}
      for k, n in pairs(c.hist) do h[#h + 1] = k .. " x" .. n end
      table.sort(h)
      local craters = c.surface.count_tiles_filtered{name = {"nuclear-crater", "nuclear-deep", "nuclear-shallow", "nuclear-high", "nuclear-ground"}}
      say("CASE", c.name, "| hits", c.hits, "| crater tiles", craters, "| clouds",
        c.surface.count_entities_filtered{name = "dangerous-radiation-cloud"}, "| dummy damage", table.concat(h, ", "))
    end
    script.finish_test(true)
  end
  return steps
end

-- The util projectile with a quality given to create_entity, and what that does.
tests.util = function()
  local steps = {}
  steps[1] = function()
    for _, q in pairs(prototypes.quality["legendary"] and {"normal", "legendary"} or {"normal"}) do
      local s = lab("u-" .. q)
      case("util/" .. q, s, 60)
      local e = s.create_entity{name = "warhead-util-projectile-atomic-20t", position = {-1, 0}, target = {0, 0}, speed = 100,
        max_range = 1, force = "player", quality = q}
      say("util", q, qname(e))
    end
  end
  steps[600] = function() script.finish_test(true) end
  return steps
end

local function site(name, recipe, warhead, wq, sq)
  local s = lab("site", 9)
  case(name .. "/" .. sq .. " " .. warhead .. "/" .. wq, s, 45)
  local b = s.create_entity{name = name, position = {0, 0}, force = "player", raise_built = true, quality = sq}
  if recipe then b.set_recipe(recipe, wq) end
  if recipe then
    for _, i in pairs(prototypes.recipe[recipe].ingredients) do
      say("inserted", i.name, b.insert{name = i.name, quality = wq, count = i.amount})
    end
  else say("inserted", warhead, wq, b.insert{name = warhead, quality = wq, count = 1}) end
  return b
end
local function site_test(name, recipe, warhead, wq, sq)
  return function()
    local b
    local steps = {[1] = function() b = site(name, recipe, warhead, wq, sq) say("site", qname(b), "max health", b.max_health, "speed", b.crafting_speed) end}
    for _, t in pairs({60, 300, 480, 490, 1190, 1210}) do
      steps[t] = function()
        if b.valid then
          local r, q = b.get_recipe()
          say("tick", t, "recipe", r and r.name, q and q.name, "progress", b.crafting_progress, "output", serpent.line(b.get_output_inventory().get_contents()))
        else say("tick", t, "site gone") end
      end
    end
    steps[4500] = function()
      local tn = remote.call("True-Nukes Scripts", "getGlobal")
      say("tests counted", serpent.line(tn.nuclearTests))
      script.finish_test(true)
    end
    return steps
  end
end
tests.site_nn = site_test("nuclear-test-site", nil, "TN-warhead-20--1", "normal", "normal")
tests.site_legsite = site_test("nuclear-test-site", nil, "TN-warhead-20--1", "normal", "legendary")
tests.site_legwar = site_test("nuclear-test-site", nil, "TN-warhead-20--1", "legendary", "normal")
tests.fusion_legwar = site_test("fusion-test-site", "detonation-atomic-2-stage-15kt-1", "TN-warhead-big--1", "legendary", "normal")

-- Ghosts and replaced entities round a 20 t blast; legendary assembler, chest, car, tile ghost.
tests.ghosts = function()
  local steps = {}
  local s, before
  steps[1] = function()
    s = lab("g", 9)
    game.forces.player.technologies["construction-robotics"].researched = true
    case("ghosts", s)
    for i, d in pairs({8, 25, 40, 60, 90, 130}) do
      for j, q in pairs({"normal", "legendary"}) do
        local a = s.create_entity{name = "assembling-machine-3", position = {d, j * 8 - 12}, force = "player", quality = q}
        a.set_recipe("iron-gear-wheel", q)
        local car = s.create_entity{name = "car", position = {-d, j * 8 - 12}, force = "player", quality = q}
        if i == 1 then say("max health", q, "assembler", a.max_health, "car", car.max_health) end
      end
    end
    local tg = s.create_entity{name = "tile-ghost", inner_name = "landfill", position = {200, 200}, force = "player", quality = "legendary"}
    say("tile ghost", tg and qname(tg))
    s.create_entity{name = "warhead-util-projectile-atomic-20t", position = {-1, 0}, target = {0, 0}, speed = 100, max_range = 1, force = "player"}
  end
  steps[1500] = function()
    for _, e in pairs(s.find_entities_filtered{name = {"entity-ghost", "assembling-machine-3", "car"}}) do
      local r, q
      if e.name == "assembling-machine-3" then r, q = e.get_recipe() end
      say("left", e.name == "entity-ghost" and ("ghost of " .. e.ghost_name) or e.name, e.quality.name, "x", e.position.x,
        "health", e.name ~= "entity-ghost" and string.format("%.0f/%.0f", e.health, e.max_health) or "", "recipe", r and r.name, q and q.name)
    end
    script.finish_test(true)
  end
  return steps
end

-- Fire shield: shield buffer, and how many thermobaric (0.5 MJ) or thermal (1 MJ) hits it can pay for, per quality.
tests.shield = function()
  return {[1] = function()
    local p = game.players[1]
    if not p.character then p.create_character() end
    for _, q in pairs({"normal", "uncommon", "legendary"}) do
      local inv = game.create_inventory(1)
      inv.insert{name = "power-armor-mk2", count = 1}
      local grid = inv[1].grid or inv[1].create_grid()
      local e = grid.put{name = "fire-shield-equipment", quality = q}
      say("shield", q, "max energy", e.max_energy, "max shield", e.max_shield, "quality", e.quality.name)
    end
    script.finish_test(true)
  end}
end

-- Recipes with modules: the fast centrifuge with both slots filled, its output counted each tick.
local function craft(recipe, module, mq, rounds, opts)
  local s = game.surfaces["craft"] or lab("craft", 2)
  opts = opts or {}
  local kind = opts.machine or "q-centrifuge"
  local m = s.create_entity{name = kind, position = {opts.x or 0, opts.y or 0}, force = "player"}
  s.create_entity{name = "electric-energy-interface", position = {(opts.x or 0) + 5, opts.y or 0}, force = "player"}
  s.create_entity{name = "substation", position = {(opts.x or 0) + 5, (opts.y or 0) + 4}, force = "player"}
  m.set_recipe(recipe)
  local slots = m.get_module_inventory()
  local put = slots.insert{name = module, quality = mq, count = #slots}
  return {m = m, recipe = recipe, module = module, mq = mq, put = put, slots = #slots, rounds = rounds, done = 0, out = {}, used = {}}
end
tests.craft = function()
  local jobs = {}
  local steps = {}
  steps[1] = function()
    game.forces.player.enable_all_recipes()
    for _, q in pairs({"uncommon", "rare", "epic", "legendary"}) do game.forces.player.unlock_quality(q) end
    local list = {
      {"kovarex-enrichment-process", "quality-module-3", "legendary"},
      {"advanced-kovarex-enrichment-process", "quality-module-3", "legendary"},
      {"californium-processing", "quality-module-3", "legendary"},
      {"advanced-californium-processing", "quality-module-3", "legendary"},
      {"kovarex-enrichment-process", "productivity-module-3", "normal"},
      {"kovarex-enrichment-process", "productivity-module-3", "legendary"},
      {"advanced-kovarex-enrichment-process", "productivity-module-3", "normal"},
      {"advanced-kovarex-enrichment-process", "productivity-module-3", "legendary"},
      {"californium-processing", "productivity-module-3", "normal"},
      {"californium-processing", "productivity-module-3", "legendary"},
      {"advanced-californium-processing", "productivity-module-3", "normal"},
      {"advanced-californium-processing", "productivity-module-3", "uncommon"},
      {"advanced-californium-processing", "productivity-module-3", "legendary"},
    }
    for i, l in pairs(list) do jobs[i] = craft(l[1], l[2], l[3], 1000, {x = 0, y = i * 12 - 78}) end
    for _, j in pairs(jobs) do
      say("modules", j.recipe, j.module, j.mq, "took", j.put, "of", j.slots, "effects", serpent.line(j.m.effects))
    end
  end
  tests.tick = function()
    for _, j in pairs(jobs) do
      if j.m.valid then
        local out = j.m.get_output_inventory()
        for _, c in pairs(out.get_contents()) do
          local k = c.name .. "/" .. c.quality
          j.out[k] = (j.out[k] or 0) + c.count
        end
        out.clear()
        for _, i in pairs(prototypes.recipe[j.recipe].ingredients) do j.used[i.name] = (j.used[i.name] or 0) + j.m.insert{name = i.name, count = i.amount} end
        if j.m.products_finished >= j.rounds and not j.done_at then
          j.done_at = j.m.products_finished
          local p = {}
          -- Crafts paid for: what was put in, less what is left in the input slots.
          local first = prototypes.recipe[j.recipe].ingredients[1]
          local paid = (j.used[first.name] - j.m.get_inventory(defines.inventory.crafter_input).get_item_count(first.name)) / first.amount
          for k, n in pairs(j.out) do p[#p + 1] = k .. "=" .. string.format("%.3f", n / paid) end
          table.sort(p)
          say("DONE", j.recipe, j.module, j.mq, "finished", j.done_at, "paid", paid, "bonus progress", j.m.bonus_progress, "per craft:", table.concat(p, " "))
        end
      end
    end
  end
  steps[18000] = function()
    for _, j in pairs(jobs) do if not j.done_at then say("unfinished", j.recipe, j.module, j.mq, j.m.products_finished, j.m.status) end end
    script.finish_test(true)
  end
  return steps
end

-- What a recycler gives back, and whether it takes each of our items at all.
tests.recycle = function()
  return {[1] = function()
    local s = lab("r", 2)
    game.forces.player.enable_all_recipes()
    game.forces.player.technologies["recycling"].researched = true
    for _, name in pairs({"TN-warhead-20--1", "atomic-bomb", "artillery-shell-atomic-20t", "nuclear-test-site", "fusion-test-site",
      "fire-shield-equipment", "californium", "tritium-canister", "recycler", "assembling-machine-3"}) do
      local r = s.create_entity{name = "recycler", position = {0, 0}, force = "player"}
      for _, q in pairs({"normal", "legendary"}) do say("recycler", name, q, "inserted", r.insert{name = name, quality = q, count = 1}) r.get_inventory(defines.inventory.crafter_input).clear() end
      r.destroy()
    end
    script.finish_test(true)
  end}
end

-- A normal and a legendary car in the fire wave of a thermobaric blast (fire_damage_entity).
tests.cars = function()
  storage.cars = true
  return {[1] = function()
    for _, q in pairs({"normal", "legendary"}) do
      local s = lab("car-" .. q, 5)
      case("car " .. q, s)
      s.create_entity{name = "car", position = {35, 0}, force = "player", quality = q}
      s.create_entity{name = "warhead-util-projectile-thermobaric-2", position = {-1, 0}, target = {0, 0}, speed = 100,
        max_range = 1, force = "player"}
    end
  end, [400] = function() script.finish_test(true) end}
end

-- Whether the turret's or the ammo's quality lengthens the range: a target 24 tiles off.
tests.range = function()
  return {[1] = function()
    for i, l in pairs({{"normal", "normal"}, {"normal", "legendary"}, {"legendary", "normal"}}) do
      local s = lab("rg" .. i, 4)
      case("turret " .. l[1] .. " ammo " .. l[2], s)
      local t = s.create_entity{name = "gun-turret", position = {0, 0}, force = "player", quality = l[1]}
      t.insert{name = "rounds-magazine-atomic-0_5t", quality = l[2], count = 1}
      s.create_entity{name = "small-worm-turret", position = {24, 0}, force = "enemy"}
    end
  end, [1200] = function()
    for _, c in pairs(cases) do say("range", c.name, "hits", c.hits) end
    script.finish_test(true)
  end}
end

local steps
script.on_event(defines.events.on_tick, function(event)
  if not steps then
    say("arg", script.test_arg, "quality active", script.active_mods["quality"])
    steps = tests[script.test_arg]()
    storage.start = event.tick - 1
  end
  local f = steps[event.tick - storage.start]
  if f then f() end
  if tests.tick then tests.tick() end
end)

script.on_event(defines.events.on_script_trigger_effect, function(event)
  if not string.match(event.effect_id, "Weapon hit") then return end
  local c = cases[event.surface_index]
  if c then c.hits = c.hits + 1 end
  local tn = remote.call("True-Nukes Scripts", "getGlobal")
  local w = tn.blastWaves[#tn.blastWaves]
  local p = event.target_position
  say("HIT", c and c.name, "|", event.effect_id, "| event.quality", event.quality, "| source", qname(event.source_entity),
    "| cause", qname(event.cause_entity), "| at", p and string.format("%.1f,%.1f", p.x, p.y), "| wave max", w and w.max, "r", w and w.r, "damage", w and w.damage_init)
end)

script.on_event(defines.events.on_entity_damaged, function(event)
  local c = cases[event.entity.surface.index]
  if event.entity.name == "car" then
    if storage.cars then say("car", event.entity.quality.name, event.damage_type.name, string.format("%.4g", event.original_damage_amount), "health left", string.format("%.0f", event.final_health)) end
    return
  end
  if not (c and c.dummy == event.entity) then return end
  local k = event.damage_type.name .. " " .. string.format("%.4g", event.original_damage_amount)
  c.hist[k] = (c.hist[k] or 0) + 1
end, {{filter = "name", name = "q-dummy"}, {filter = "name", name = "car"}})
```

### `data.lua`

```lua
-- A target that survives every blast here and breathes, so the radiation clouds hurt it.
local dummy = table.deepcopy(data.raw.turret["small-worm-turret"])
dummy.name = "q-dummy"
dummy.max_health = 1e7
dummy.resistances = {}
dummy.attack_parameters.range = 1
dummy.prepare_range = 1
dummy.autoplace = nil
data:extend{dummy}

-- A centrifuge 600 times as fast, so that whole crafts, with their quality rolls and productivity
-- bonus, run in a few ticks.
local fast = table.deepcopy(data.raw["assembling-machine"]["centrifuge"])
fast.name = "q-centrifuge"
fast.crafting_speed = 600
fast.energy_source = {type = "void"}
data:extend{fast}
```

### `run.ps1`

```powershell
#Requires -Version 7.2
param([string] $Root, [string] $Tag, [string[]] $With = @(), [string] $Probe = '', [int] $Ticks = 20000,
    [string] $ProbeDir = '', [switch] $Dump, [switch] $Load, [string] $Out = $PSScriptRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $Root 'vendor/grado-factorio-tools/scripts/load-harness-lib.ps1')
$mods = @('true-nukes-refreshed', 'warheads-refreshed', 'true-nukes-graphics-refreshed' | ForEach-Object { Join-Path $Root $_ })
if ($ProbeDir) { $mods += $ProbeDir }
$h = New-LoadHarness -Mods $mods -FactorioExe 'D:\factorio-2.1\bin\x64\factorio.exe' -With $With
try {
    Write-Host "bundled: $($h.EnabledBundled -join ',')"
    if ($Load) {
        $r = Invoke-HarnessLoad -Harness $h
        "loaded $($r.Loaded) code $($r.Code)"; $r.ErrorText | Select-Object -First 20
        Copy-Item $r.OutFile (Join-Path $Out "$Tag-load.log")
        Get-Content $r.OutFile | Select-String -Pattern 'Loading mod|Warning|Error'
    }
    if ($Dump) { Copy-Item (Invoke-HarnessDump -Harness $h -Tag $Tag) (Join-Path $Out "$Tag.json"); "dumped $Tag" }
    if ($Probe) {
        Write-HarnessModList -Harness $h
        $r = Invoke-Factorio -FactorioExe $h.FactorioExe -ModDirectory $h.ModDirectory -Arguments @('--test-scenario',
            'q171-probe/p', '--test-arg', $Probe, '--test-ticks', "$Ticks") -OutputDirectory $h.Temp -Tag $Probe
        Copy-Item $r.OutFile (Join-Path $Out "$Tag.log") -Force
        Get-Content $r.OutFile | Where-Object { $_ -match '^PROBE ' }
        Get-FactorioErrorText -Result $r | Select-Object -First 25
        "exit $($r.Code)"
    }
}
finally { Remove-LoadHarness -Harness $h }
```

### `an.py`, which reads the two dumps

```python
import json,collections
b=json.load(open('base.json',encoding='utf8'));q=json.load(open('qual.json',encoding='utf8'))
OUR=['TN-','atomic','detonation','thermobaric','test-pack','test-site','californium','tritium','FOGBANK','neutron-reflector','fire-shield','advanced-kovarex']
def ours(n): return any(o in n for o in OUR)
items={}
for t in q:
    for n,p in q[t].items():
        if isinstance(p,dict) and 'stack_size' in p: items[n]=(t,p)
R=q['recipe']
ourR=[n for n in R if ours(n) and not n.endswith('-recycling')]
ourI=[n for n in items if ours(n)]
print('our recipes',len(ourR),'our items',len(ourI),collections.Counter(items[i][0] for i in ourI))
print('items without recycling recipe',[i for i in ourI if i+'-recycling' not in R])
def ings(r): return {i['name']:i.get('amount',0) for i in r.get('ingredients',[]) or [] if i.get('type')!='fluid'}
def res(r):
    o=collections.Counter()
    for i in r.get('results',[]) or []:
        if i.get('type')=='fluid': continue
        a=i.get('amount'); a=(i['amount_min']+i['amount_max'])/2 if a is None else a
        o[i['name']]+=(a+i.get('extra_count_fraction',0))*i.get('independent_probability',i.get('probability',1))
    return o
selfr=[];rev=[];empty=[]
for i in ourI:
    r=R.get(i+'-recycling')
    if not r: continue
    o=res(r)
    (selfr if set(o)=={i} else rev).append(i)
print('self recycle',len(selfr),selfr);print('reverse',len(rev))
prod=collections.defaultdict(list)
for n,r in R.items():
    if n.endswith('-recycling'): continue
    for i,a in res(r).items(): prod[i].append((n,a))
print('OUR items with more than one recipe')
for i in ourI:
    if len(prod[i])>1: print(' ',i,prod[i])
print('our items with none',[i for i in ourI if not prod[i]])
print('MAX recycle return / recipe cost, per item, and per producing recipe')
bad=[]
for i in ourI:
    r=R.get(i+'-recycling')
    if not r or i in selfr: continue
    o=res(r)
    for n,a in prod[i]:
        c=ings(R[n])
        for k,v in o.items():
            cost=c.get(k,0)/a
            ratio=v/cost if cost else float('inf')
            if ratio>0.2500001: bad.append((i,n,k,v,cost,ratio))
print('ratios above 25%:',len(bad),bad[:20])
print('allow_productivity in ours',[n for n in ourR if R[n].get('allow_productivity')])
print('allow_quality False in ours',[n for n in ourR if R[n].get('allow_quality') is False])
print('allow_quality False vanilla',[n for n in R if R[n].get('allow_quality') is False])
print('vanilla prod + catalyst')
for n,r in R.items():
    if n.endswith('-recycling'): continue
    c=ings(r); o=res(r)
    cat=set(c)&set(o)
    if cat: print('  catalyst',n,'prod',r.get('allow_productivity'),'quality',r.get('allow_quality',True),'cats',r.get('categories'),{k:(c[k],round(o[k],3)) for k in cat},[ (x['name'],x.get('ignored_by_productivity'),x.get('ignored_by_stats')) for x in r['results']])
print('spoof recycle unlock:')
eff=[e['recipe'] for e in q['technology']['recycling']['effects']]
print(len(eff),'unlocked by recycling; ours',len([e for e in eff if ours(e)]))
for n in ['TN-warhead-20--1-recycling','atomic-bomb-recycling','TN-warhead-big--1-recycling','nuclear-test-site-recycling','test-pack-atomic-20t-1-recycling','detonation-atomic-20t-1-recycling','detonation-atomic-2-stage-15kt-1-recycling','detonation-atomic-4t-1-recycling','californium-recycling','tritium-canister-recycling','neutron-reflector-recycling','FOGBANK-recycling','fire-shield-equipment-recycling']:
    print(n, dict(res(R[n])) if n in R else None, R.get(n,{}).get('hidden'))
print([n for n in ourI if n.startswith('small-rocket') or n.startswith('big-rocket') or n.startswith('capsule') or n.startswith('land-mine') or n.startswith('shotgun') or n.startswith('rounds')or n.startswith('artill')or n.startswith('cannon')])
print('util', [n for n in q['artillery-projectile'] if 'util' in n][:40])
print('util items',[n for n in ourI if 'util' in n], 'enabled util recipes',[n for n in ourR if 'util' in n and R[n].get('enabled',True)])
# differences the mods make to ours with quality on
for t in b:
    for n in b[t]:
        if ours(n) and t in q and q[t].get(n)!=b[t][n]: print('changed',t,n)
print('new ours types',collections.Counter(t for t in q for n in q[t] if ours(n) and n not in b.get(t,{})))
json.dump({n:R[n] for n in R if n.endswith('-recycling') and ours(n)},open('rec.json','w'))
for e in ['recycler','centrifuge','chemical-plant','nuclear-test-site','fusion-test-site','assembling-machine-3']:
    for t in q:
        if e in q[t] and t in('furnace','assembling-machine'): p=q[t][e];print(e,t,p.get('module_slots'),p.get('allowed_effects'),p.get('crafting_speed'))
print('fire shield',q['energy-shield-equipment']['fire-shield-equipment'])
```
