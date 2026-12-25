-- Port probe. Runs under --test-scenario tn-port-probe/p, which gives a player, and picks its probe
-- from --test-arg. Every line it prints starts with PROBE, and the last is PROBE RESULT.
-- Redone from the 2.1 spike's probe (#12) for #21.

-- The blast module's own exports, driven directly by the blastdamage and qualitydamage probes.
local blast_system = require("__true-nukes-refreshed__/scripts/blast-system")
-- What a blast looks at, driven directly by the blasttargets probe.
local blast_targets = require("__true-nukes-refreshed__/scripts/blast-targets")
-- The heat's, driven directly by the qualitydamage probe.
local thermal_system = require("__true-nukes-refreshed__/scripts/thermal-system")

-- port-probe.ps1 writes windowed.lua, which returns the probe's name, into the copy of this mod
-- for a windowed run (achieve, achievecheat, everything, crateredges, testgui, factoriopedia and the
-- multiforce probes); no other run has it.
-- windowed_probe is that name, or nil.
local has_windowed, windowed_probe = pcall(require, "windowed")
if not has_windowed then windowed_probe = nil end

local function say(...)
  -- select keeps nil arguments, which pairs over {...} would skip.
  local parts = {}
  for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
  local line = "PROBE " .. table.concat(parts, " ")
  print(line)
  -- A windowed game buffers stdout, and the runner kills it, so the tail of stdout is lost. The
  -- runner reads this file in script-output instead.
  if windowed_probe then helpers.write_file("probe.txt", line .. "\n", true) end
end

local function surface() return game.surfaces[1] end

local function generate(position, radius_chunks, on)
  on = on or surface()
  on.request_to_generate_chunks(position, radius_chunks or 2)
  on.force_generate_chunk_requests()
end

local function player_with_character()
  local p = game.players[1]
  if p and not p.character then p.create_character() end
  return p
end

local function finish(passed, why)
  say("RESULT", passed and "PASS" or "FAIL", why or "")
  script.finish_test(passed)
end

-- A probe's checks: the first function says one, good or not, and the second whether all were good.
local function checker(name)
  local ok = true
  return function(good, ...)
    say(name, good and "ok" or "WRONG", ...)
    if not good then ok = false end
  end, function() return ok end
end

local function effects_named(pattern)
  local n = 0
  for _, e in pairs(storage.effects) do
    if string.match(e.id, pattern) then n = n + 1 end
  end
  return n
end

local function crater_tiles()
  return surface().count_tiles_filtered{name = {"nuclear-crater", "nuclear-deep", "nuclear-shallow", "nuclear-high"}}
end

-- Fire a warhead's util projectile at a position, as nukeBuildingDetonate in
-- true-nukes-refreshed/scripts/building-system.lua does.
-- source, if given, is the entity the blast is credited to, as the building is there.
local function detonate(name, position, source)
  generate(position, 2)
  local e = surface().create_entity{name = "warhead-util-projectile" .. name, position = {position.x - 1, position.y},
    target = position, speed = 100, max_range = 1, force = "player", source = source}
  say("fired", "warhead-util-projectile" .. name, e and "created" or "NOT CREATED")
  return e
end

local function research_prerequisites(tech_name)
  local tech = game.forces.player.technologies[tech_name]
  for name, _ in pairs(tech.prerequisites) do game.forces.player.technologies[name].researched = true end
end

-- Set by the qualitydamage probe: called with the surface index as a weapon hits, and with each
-- on_entity_damaged event of its heat targets and car. The fireshield probe sets the second, for
-- its vehicles, and the blastsurface probe the second and the third, which gets every
-- on_entity_died event.
local on_weapon_hit, on_target_damaged, on_target_died

-- Each probe returns a list of {tick, function}. A function may call finish.
local probes = {}

-- The generated shotgun items, sorted: two buckshot and four slug, the list
-- scripts/tests/shotgun-items.ps1 requires. Birdshot has none (CLAUDE.md, Left deliberately).
local SHOTGUN_ITEMS = {"shotgun-shell-buckshot-atomic-0_1t", "shotgun-shell-buckshot-atomic-0_5t",
  "shotgun-shell-slug-atomic-0_1t", "shotgun-shell-slug-atomic-0_5t", "shotgun-shell-slug-atomic-2t",
  "shotgun-shell-slug-atomic-4t"}

-- Generated shotgun ammo fired at worms from the probe mod's shotgun turrets, a gun turret that
-- takes shotgun shells (#187), one per item, far apart. A pass needs, for every item, the worm
-- damaged or killed and a hit within 4 tiles of the worm: a blast at the turret can reach a worm 14
-- tiles away, so damage alone does not show the shot got there. A worm can die with no damage
-- event, because the crater script removes entities itself. It runs on a surface of its own made
-- only of lab tiles, so there are no trees, rocks, water or enemy bases: on the random default map
-- a turret took a closer enemy, or a shell went off on a tree in its path, and the run failed for
-- reasons that are not the shell's. The probe's own worm is the only enemy each turret can see.
probes.shotgunclear = function()
  local items = {}
  for name, _ in pairs(prototypes.item) do
    if string.match(name, "^shotgun%-shell%-%a+%-") then items[#items + 1] = name end
  end
  table.sort(items)
  say("shotgun items", #items, table.concat(items, ","))
  local spots = {}
  return {
    {1, function()
      local lab = game.create_surface("tn-port-probe-lab")
      lab.generate_with_lab_tiles = true
      for i, name in pairs(items) do
        local pos = {x = i * 700, y = 0}
        generate(pos, 2, lab)
        local turret = lab.create_entity{name = "tn-probe-shotgun-turret", position = pos, force = "player"}
        local inserted = turret.insert{name = name, count = 10}
        local worm = lab.create_entity{name = "small-worm-turret", position = {pos.x + 14, pos.y}, force = "enemy"}
        storage.worm_damage[worm.unit_number] = 0
        spots[i] = {name = name, pos = pos, turret = turret, worm = worm, unit = worm.unit_number, inserted = inserted}
        say("placed", name, "inserted", inserted, "worm", worm.valid,
          "other entities", lab.count_entities_filtered{position = pos, radius = 60} - 2)
      end
    end},
    {900, function()
      local ok = table.concat(items, " ") == table.concat(SHOTGUN_ITEMS, " ")
      for _, s in pairs(spots) do
        local left = (s.turret.valid and s.turret.get_item_count(s.name)) or "turret-gone"
        local wx, hits, near_worm = s.pos.x + 14, {}, 0
        for _, e in pairs(storage.effects) do
          if e.position and math.abs(e.position.x - s.pos.x) < 60 and string.match(e.id, "Weapon hit") then
            local dx, dy = e.position.x - s.pos.x, e.position.y - s.pos.y
            hits[#hits + 1] = string.format("(%.1f,%.1f)", dx, dy)
            if math.sqrt((e.position.x - wx) ^ 2 + dy ^ 2) <= 4 then near_worm = near_worm + 1 end
          end
        end
        local damage = storage.worm_damage[s.unit]
        say("shotgun", s.name, "inserted", s.inserted, "left", left,
          "worm", s.worm.valid and string.format("%.0f/%.0f", s.worm.health, s.worm.max_health) or "dead",
          "damage", string.format("%.0f", damage), "hits", #hits, "near worm", near_worm,
          "offsets from turret", table.concat(hits, " "))
        if (damage == 0 and s.worm.valid) or near_worm == 0 then ok = false end
      end
      finish(ok, "all " .. #SHOTGUN_ITEMS .. " generated shotgun items damaged or killed their worm with a hit within 4 tiles of it")
    end},
  }
end

-- Where the generated cannon and shotgun shells go (#187): seven cannon shells and the shotgun
-- items. A pass needs, for each cannon shell, a tank to take it in its cannon slot, and to take
-- none once that slot is full of base's cannon shells, which leaves its machine gun and its
-- flamethrower to refuse it; for each shotgun shell, a tank to take none and the probe mod's
-- shotgun turret to take it; and a gun turret to take none of them. Base's firearm magazine must go
-- in the tank's machine gun slot and the gun turret, so that a refusal is not a slot that takes
-- nothing, and the shotgun turret must take base's shotgun shell and no magazine.
local CANNON_ITEMS = {"cannon-shell-atomic-0_1t", "cannon-shell-atomic-0_5t", "cannon-shell-atomic-20t",
  "cannon-shell-atomic-2t", "cannon-shell-atomic-4t", "cannon-shell-atomic-8t", "cannon-shell-thermobaric-1"}
local CANNON_SLOT, MACHINE_GUN_SLOT = 1, 2
probes.shellslots = function()
  local function names(pattern)
    local found = {}
    for name, _ in pairs(prototypes.item) do
      if string.match(name, pattern) then found[#found + 1] = name end
    end
    table.sort(found)
    return found
  end
  -- How many of a shell an entity takes, and the ammo slot of a tank it went in, or 0.
  local function take(entity, shell)
    local inv = entity.get_inventory(entity.type == "car" and defines.inventory.car_ammo or defines.inventory.turret_ammo)
    local taken, slot = inv.insert{name = shell, count = 1}, 0
    for i = 1, #inv do
      if inv[i].valid_for_read and inv[i].name == shell then slot = i end
    end
    return taken, slot
  end
  return {
    {1, function()
      generate({x = 0, y = 0}, 2)
      local function fresh(name)
        return surface().create_entity{name = name, position = {x = 0, y = 0}, force = "player"}
      end
      local function try(name, shell, filled)
        local entity = fresh(name)
        if filled then entity.get_inventory(defines.inventory.car_ammo)[CANNON_SLOT].set_stack{name = "cannon-shell", count = prototypes.item["cannon-shell"].stack_size} end
        local taken, slot = take(entity, shell)
        entity.destroy()
        return taken, slot
      end
      local check, passed = checker("shellslots")
      local _, magazine_slot = try("tank", "firearm-magazine")
      check(magazine_slot == MACHINE_GUN_SLOT, "tank takes firearm-magazine in slot", magazine_slot)
      check(try("gun-turret", "firearm-magazine") == 1, "gun turret takes firearm-magazine")
      local base_shell, magazine = try("tn-probe-shotgun-turret", "shotgun-shell"), try("tn-probe-shotgun-turret", "firearm-magazine")
      check(base_shell == 1 and magazine == 0, "shotgun turret takes shotgun-shell", base_shell, "firearm-magazine", magazine)
      local cannon = names("^cannon%-shell%-")
      local shotgun = names("^shotgun%-shell%-%a+%-")
      for kind, lists in pairs({cannon = {cannon, CANNON_ITEMS}, shotgun = {shotgun, SHOTGUN_ITEMS}}) do
        local found, wanted = table.concat(lists[1], " "), table.concat(lists[2], " ")
        check(found == wanted, "the", kind, "items are", found, found == wanted and "" or "want " .. wanted)
      end
      for _, shell in pairs(cannon) do
        local taken, slot = try("tank", shell)
        local with_full_cannon, other_slot = try("tank", shell, true)
        local turret = try("gun-turret", shell)
        check(taken == 1 and slot == CANNON_SLOT and with_full_cannon == 0 and turret == 0, shell, "tank slot", slot,
          "with the cannon full", with_full_cannon, "in slot", other_slot, "gun turret", turret)
      end
      for _, shell in pairs(shotgun) do
        local taken, slot = try("tank", shell)
        local turret = try("gun-turret", shell)
        local shotgun_turret = try("tn-probe-shotgun-turret", shell)
        check(taken == 0 and turret == 0 and shotgun_turret == 1, shell, "tank", taken, "in slot", slot,
          "gun turret", turret, "shotgun turret", shotgun_turret)
      end
      finish(passed(), "the tank's cannon takes the cannon shells, and its machine gun and a gun turret refuse them and the shotgun shells")
    end},
  }
end

-- A test-site building: insert a warhead, wait for the craft, see the detonation and, when a
-- technology is named, its research.
local function test_site_probe(site, recipe, warhead, effect, tech, wait)
  return function()
    local building
    return {
      {1, function()
        if tech then research_prerequisites(tech) end
        local p = player_with_character()
        p.insert{name = "TN-warhead-20--1", count = 1}
        local pos = {x = 0, y = -200}
        generate(pos, 3)
        building = surface().create_entity{name = site, position = pos, force = "player", raise_built = true}
        say("built", site, building and building.valid)
        if recipe then say("set_recipe", recipe, pcall(function() building.set_recipe(recipe) end)) end
        say("inserted", warhead, building.insert{name = warhead, count = 1})
      end},
      {math.floor(wait / 2), function()
        if building.valid then
          say("progress", building.crafting_progress, "recipe", building.get_recipe() and building.get_recipe().name)
        end
      end},
      {wait, function()
        local researched = tech and game.forces.player.technologies[tech].researched
        say("site", site, "valid", building.valid, "effects", effects_named(effect), "tech", tech, researched,
          "crater", crater_tiles())
        finish(effects_named(effect) > 0 and (not tech or researched), "detonated" .. (tech and " and researched" or ""))
      end},
    }
  end
end

probes.testsite = test_site_probe("nuclear-test-site", nil, "TN-warhead-20--1", "Atomic Weapon hit 20t", "atomic-bomb", 1800)
probes.testsite15 = test_site_probe("nuclear-test-site", nil, "TN-warhead-15k--1", "Atomic Weapon hit 15kt", nil, 4500)
probes.fusionsite = test_site_probe("fusion-test-site", "detonation-atomic-2-stage-15kt-1", "TN-warhead-big--1",
  "Atomic Weapon hit 15kt", nil, 4500)

-- Warheads in test sites, each on a lab-tile surface of its own. missing() returns what the run
-- lacks for the probe, or nil. A pass needs, for each case, its blast's trigger effect once on its
-- surface with the warhead's quality in event.quality, no other blast there, and its test counted
-- once.
local function site_cases_probe(name, cases, missing, passed)
  return function()
    return {
      {1, function()
        local lacks = missing()
        if lacks then
          finish(false, lacks)
          return
        end
        player_with_character()
        for i, case in pairs(cases) do
          local lab = game.create_surface("tn-" .. name .. "-" .. i)
          lab.generate_with_lab_tiles = true
          generate({x = 0, y = 0}, 3, lab)
          case.surface = lab.index
          local building = lab.create_entity{name = case.site, position = {x = 0, y = 0}, force = "player", raise_built = true}
          if case.recipe then building.set_recipe(case.recipe, case.quality) end
          say(name, case.site, "inserted", case.quality, case.warhead,
            building.insert{name = case.warhead, count = 1, quality = case.quality})
        end
      end},
      {4500, function()
        local ok = true
        local tests = (remote.call("True-Nukes Scripts", "getGlobal").nuclearTests or {})[game.forces.player.index] or {}
        for _, case in pairs(cases) do
          local right, wrong, seen = 0, 0, {}
          for _, e in pairs(storage.effects) do
            if e.surface == case.surface and string.match(e.id, "Weapon hit") then
              seen[#seen + 1] = e.id .. " " .. tostring(e.quality)
              if e.id == case.effect and e.quality == case.quality then right = right + 1 else wrong = wrong + 1 end
            end
          end
          say(name, case.site, case.quality, case.warhead, "blasts", table.concat(seen, ","),
            case.pack, tests[case.pack])
          if right ~= 1 or wrong > 0 or tests[case.pack] ~= 1 then ok = false end
        end
        finish(ok, passed)
      end},
    }
  end
end

-- Warheads above normal quality (#190): a legendary 20 t and an uncommon 500 t in
-- nuclear-test-sites, and a legendary 15 kt two-stage in a fusion-test-site. It needs the quality
-- mod, port-probe.ps1 -With quality.
probes.qualitysite = site_cases_probe("qualitysite", {
  {site = "nuclear-test-site", warhead = "TN-warhead-20--1", quality = "legendary",
    effect = "Atomic Weapon hit 20t", pack = "test-pack-atomic-20t-1"},
  {site = "nuclear-test-site", warhead = "TN-warhead-500--1", quality = "uncommon",
    effect = "Atomic Weapon hit 500t", pack = "test-pack-atomic-500t-1"},
  {site = "fusion-test-site", warhead = "TN-warhead-big--1", quality = "legendary",
    recipe = "detonation-atomic-2-stage-15kt-1", effect = "Atomic Weapon hit 15kt",
    pack = "test-pack-atomic-2-stage-15kt-1"},
}, function()
  if not script.active_mods["quality"] then
    return "this probe needs the quality mod: run port-probe.ps1 with -With quality"
  end
end, "each warhead detonated at its own quality and its test was counted once")

-- The three 3-stage atomic warheads at 15 kt in fusion-test-sites with enable-big-fusion-weapons off
-- (#190), which leaves out the detonation items of 1 Mt and above. It needs that setting off,
-- through port-probe.ps1 -Settings.
probes.fusionsmall = site_cases_probe("fusionsmall", {
  {site = "fusion-test-site", warhead = "TN-warhead-big--1", quality = "normal",
    recipe = "detonation-atomic-2-stage-15kt-1", effect = "Atomic Weapon hit 15kt",
    pack = "test-pack-atomic-2-stage-15kt-1"},
  {site = "fusion-test-site", warhead = "TN-warhead-big--2", quality = "normal",
    recipe = "detonation-atomic-2-stage-15kt-2", effect = "Atomic Weapon hit 15kt",
    pack = "test-pack-atomic-2-stage-15kt-2"},
  {site = "fusion-test-site", warhead = "TN-warhead-big--3", quality = "normal",
    recipe = "detonation-atomic-2-stage-15kt-3", effect = "Atomic Weapon hit 15kt",
    pack = "test-pack-atomic-2-stage-15kt-3"},
}, function()
  if settings.startup["enable-big-fusion-weapons"].value then
    return 'this probe needs big fusion weapons off: run port-probe.ps1 with -Settings @{ "enable-big-fusion-weapons" = $false }'
  end
end, "each 3-stage warhead detonated and its test was counted once")

-- Nuclear tests counted per force (#115), each a real detonation at a test site on a lab-tile
-- surface of its own, so that no blast reaches another site. Every prerequisite of the four
-- tested technologies is researched at the start but the tested ones and expanded-atomics, which
-- full-fission-atomics needs, and all four must then be unresearched. The 500 t, 20 t-3 and 100 kt
-- tests start at once. A second force, tn-testcount-b, has every prerequisite of
-- compact-full-fission-weapons researched and makes its 20 t-3 test alone. By tick 3000 the first
-- two of the player's are counted, once each, and atomic-bomb, full-fission-atomics (which waits
-- for expanded-atomics) and compact-full-fission-weapons are unresearched, compact-fusion-weapons
-- too unless its test is counted; the second force's compact-full-fission-weapons, one of its two
-- tests done and nothing else missing, is unresearched. The 20 t-1 and 15 kt tests follow. By
-- tick 8500 they and the 100 kt test are counted once each and have completed atomic-bomb and
-- compact-fusion-weapons, and compact-full-fission-weapons, both its tests done, waits for its
-- prerequisite full-fission-atomics. Then expanded-atomics, researched by script, completes
-- full-fission-atomics, its test made before, and that completion compact-full-fission-weapons.
-- Each step's state is printed, with the counts read through getGlobal; a pass needs each as
-- described.
local TESTED = {"atomic-bomb", "full-fission-atomics", "compact-full-fission-weapons", "compact-fusion-weapons"}
local HELD_BACK = "expanded-atomics"
local ONE_TEST_FORCE = "tn-testcount-b"

-- A tested technology's trigger description on the technology screen (#115), windowed because a
-- headless run draws nothing. The prerequisites of compact-full-fission-weapons are researched and
-- the screen opened on it; the still, script-output/testgui/technology.png, should show its two
-- tests. No tick followed once the screen was open, so the still is asked for and the result
-- printed in the tick that opens it, though port-probe.ps1 asks for a second between the two (it
-- was copied in each run so far), and a run shows one technology: testcount prints all four
-- descriptions. A pass needs the still asked for here and, in port-probe.ps1, its file written and
-- not empty; what it shows is for a person. The message after a test is not shown: in a first
-- version, stills taken after one showed no chat.
probes.testgui = function()
  return {
    {1, function()
      local p = player_with_character()
      local force = game.forces.player
      for prerequisite, _ in pairs(force.technologies["compact-full-fission-weapons"].prerequisites) do
        force.technologies[prerequisite].researched = true
      end
      p.open_technology_gui("compact-full-fission-weapons")
      local taken, err = pcall(game.take_screenshot, {player = p, path = "testgui/technology.png",
        show_gui = true, resolution = {1920, 1080}})
      say("screenshot", "technology", taken and "asked" or ("FAILED " .. tostring(err)))
      finish(taken, "the technology screen's still asked for")
    end},
  }
end

-- The Factoriopedia pages of a warhead, of the fire shield and of a land mine, with the lines that
-- say what quality does (#195), windowed because a headless run draws nothing. The stills,
-- warhead.png, shield.png and mine.png in script-output/factoriopedia/, should each show its line
-- once. A pass needs all three asked for here and, in port-probe.ps1, their files written and not
-- empty; what they show is for a person. Needs the quality mod.
probes.factoriopedia = function()
  if not script.active_mods["quality"] then
    return {{1, function()
      finish(false, "this probe needs the quality mod: run port-probe.ps1 with -With quality")
    end}}
  end
  local ok = true
  local function open(name)
    game.players[1].open_factoriopedia_gui(prototypes.item[name])
  end
  local function still(file)
    local taken, err = pcall(game.take_screenshot, {player = game.players[1], show_gui = true,
      path = "factoriopedia/" .. file .. ".png", resolution = {1920, 1080}})
    say("screenshot", file, taken and "asked" or ("FAILED " .. tostring(err)))
    ok = ok and taken
  end
  return {
    {1, function()
      player_with_character()
      game.forces.player.research_all_technologies()
      open("TN-warhead-20--1")
    end},
    {30, function() still("warhead") end},
    {60, function() open("fire-shield-equipment") end},
    {90, function() still("shield") end},
    {120, function() open("land-mine-atomic-2t") end},
    {150, function() still("mine") end},
    {240, function() finish(ok, "the three stills asked for") end},
  }
end

probes.testcount = function()
  local force, ok, sites = nil, true, {}
  local function researched(name) return force.technologies[name].researched end
  local function test_site(site, recipe, warhead, owner)
    local pos = {x = 0, y = 0}
    local lab = game.create_surface("tn-testcount-" .. #sites + 1)
    lab.generate_with_lab_tiles = true
    generate(pos, 3, lab)
    local building = lab.create_entity{name = site, position = pos, force = owner or "player", raise_built = true}
    sites[#sites + 1] = building
    if recipe then
      building.set_recipe(recipe)
      for _, i in pairs(prototypes.recipe[recipe].ingredients) do
        say("testcount", site, "on", building.surface.name, "inserted", i.name, building.insert{name = i.name, count = i.amount})
      end
    else
      say("testcount", site, "on", building.surface.name, "inserted", warhead, building.insert{name = warhead, count = 1})
    end
  end
  local function state(step)
    local tests = (remote.call("True-Nukes Scripts", "getGlobal").nuclearTests or {})[force.index] or {}
    local parts = {}
    for pack, n in pairs(tests) do parts[#parts + 1] = pack .. "=" .. n end
    table.sort(parts)
    local techs = {}
    for _, name in pairs(TESTED) do techs[#techs + 1] = name .. "=" .. tostring(researched(name)) end
    say("testcount", step, "counts", table.concat(parts, " "), "researched", table.concat(techs, " "))
    for _, b in pairs(sites) do
      if b.valid then
        say("testcount site", b.name, b.surface.name, "progress", b.crafting_progress, "status", b.status, "health", b.health, "output", b.get_output_inventory().get_item_count())
      end
    end
    return tests
  end
  local function expect(what, value)
    say("testcount expect", what, value and "yes" or "NO")
    if not value then ok = false end
  end
  return {
    {1, function()
      force = game.forces.player
      player_with_character()
      local tested = {}
      for _, name in pairs(TESTED) do tested[name] = true end
      for _, name in pairs(TESTED) do
        for prerequisite, _ in pairs(force.technologies[name].prerequisites) do
          if not tested[prerequisite] and prerequisite ~= HELD_BACK then force.technologies[prerequisite].researched = true end
        end
      end
      for _, name in pairs(TESTED) do
        local trigger = prototypes.technology[name].research_trigger
        say("testcount trigger", name, trigger and serpent.line(trigger), "unit count",
          tostring(prototypes.technology[name].research_unit_count))
      end
      state("start")
      for _, name in pairs(TESTED) do expect(name .. " unresearched before its tests", not researched(name)) end
      local other = game.create_force(ONE_TEST_FORCE)
      for prerequisite, _ in pairs(other.technologies["compact-full-fission-weapons"].prerequisites) do
        other.technologies[prerequisite].researched = true
      end
      test_site("nuclear-test-site", nil, "TN-warhead-500--1")
      test_site("nuclear-test-site", nil, "TN-warhead-20--3")
      test_site("fusion-test-site", "detonation-atomic-2-stage-100kt-1")
      test_site("nuclear-test-site", nil, "TN-warhead-20--3", other)
    end},
    {3000, function()
      local tests = state("after the 500 t and 20 t-3 tests")
      expect("500 t test counted", tests["test-pack-atomic-500t-1"] == 1)
      expect("20 t-3 test counted once, the other force's apart", tests["test-pack-atomic-20t-3"] == 1)
      expect("atomic-bomb unresearched before its test", not researched("atomic-bomb"))
      expect("compact-fusion-weapons unresearched unless its test is counted",
        not researched("compact-fusion-weapons") or tests["test-pack-atomic-2-stage-100kt-1"] == 1)
      expect("full-fission-atomics waits for " .. HELD_BACK, not researched("full-fission-atomics"))
      expect("compact-full-fission-weapons unresearched", not researched("compact-full-fission-weapons"))
      local other = game.forces[ONE_TEST_FORCE]
      local other_tests = (remote.call("True-Nukes Scripts", "getGlobal").nuclearTests or {})[other.index] or {}
      local waiting = {}
      for prerequisite, technology in pairs(other.technologies["compact-full-fission-weapons"].prerequisites) do
        if not technology.researched then waiting[#waiting + 1] = prerequisite end
      end
      say("testcount", ONE_TEST_FORCE, "20 t-3", other_tests["test-pack-atomic-20t-3"], "prerequisites unresearched",
        #waiting, "compact-full-fission-weapons", other.technologies["compact-full-fission-weapons"].researched)
      expect(ONE_TEST_FORCE .. "'s 20 t-3 test counted", other_tests["test-pack-atomic-20t-3"] == 1)
      expect(ONE_TEST_FORCE .. " has every prerequisite of compact-full-fission-weapons", #waiting == 0)
      expect(ONE_TEST_FORCE .. "'s compact-full-fission-weapons waits for its 15 kt test",
        not other.technologies["compact-full-fission-weapons"].researched)
      test_site("nuclear-test-site", nil, "TN-warhead-20--1")
      test_site("nuclear-test-site", nil, "TN-warhead-15k--1")
    end},
    {8500, function()
      local tests = state("after the 20 t-1, 15 kt and 100 kt tests")
      expect("atomic-bomb completed by its test", researched("atomic-bomb"))
      expect("compact-fusion-weapons completed by its test", researched("compact-fusion-weapons"))
      expect("20 t-1 test counted", tests["test-pack-atomic-20t-1"] == 1)
      expect("100 kt test counted", tests["test-pack-atomic-2-stage-100kt-1"] == 1)
      expect("15 kt test counted", tests["test-pack-atomic-15kt-1"] == 1)
      expect("full-fission-atomics still waits for " .. HELD_BACK, not researched("full-fission-atomics"))
      expect("compact-full-fission-weapons, both tests done, waits for full-fission-atomics",
        not researched("compact-full-fission-weapons"))
      force.technologies[HELD_BACK].researched = true
      state("after " .. HELD_BACK .. " was researched")
      expect("full-fission-atomics completed by its earlier test", researched("full-fission-atomics"))
      expect("compact-full-fission-weapons completed in turn", researched("compact-full-fission-weapons"))
      finish(ok, "each tested technology completed once its tests were done and its prerequisites researched, and not before")
    end},
  }
end

-- Big detonations from util projectiles. Each runs alone, with ticks enough for the blast to spread.
local function big_probe(name, effect, ticks)
  return function()
    return {
      {1, function()
        -- Only the owning mod may change a runtime-global setting; the runner sets its default.
        say("optimise-100kt", settings.global["optimise-100kt"].value)
        player_with_character()
        detonate(name, {x = 0, y = 0})
      end},
      {ticks, function()
        say("effects", effect, effects_named(effect), "crater", crater_tiles(),
          "fires", surface().count_entities_filtered{type = "fire"})
        finish(effects_named(effect) > 0, name .. " detonated")
      end},
    }
  end
end

probes.big15 = big_probe("-atomic-15kt", "Atomic Weapon hit 15kt", 1200)
probes.big2s15 = big_probe("-atomic-2-stage-15kt", "Atomic Weapon hit 15kt", 1200)
probes.big100 = big_probe("-atomic-2-stage-100kt", "Atomic Weapon hit 100kt", 1200)
probes.big1M = big_probe("-atomic-2-stage-1Mt", "Atomic Weapon hit 1Mt", 1200)

-- The Continued fixture save (#22), loaded with --test-save. The expected values were measured on
-- it under #13: Factorio 2.0.77 with Continued 0.3.36, and 2.1 with the spike's mods.
local FIXTURE_NUCLEAR_TILES = 464
-- LuaTechnologyPrototype.max_level of an infinite technology (2.1.24). #13's 200 of 200 counted
-- only the finite ones; the fixture leaves the 9 infinite ones of base unresearched.
local INFINITE = 4294967295

-- Every tile named nuclear*, as #13 counted them. crater_tiles leaves out nuclear-ground.
local function nuclear_tiles()
  local names = {}
  for name, _ in pairs(prototypes.tile) do
    if string.match(name, "^nuclear") then names[#names + 1] = name end
  end
  return surface().count_tiles_filtered{name = names}
end

local function fixture_sites()
  local sites = {}
  for _, name in pairs({"nuclear-test-site", "fusion-test-site"}) do
    sites[name] = surface().find_entities_filtered{name = name}
  end
  return sites
end

-- What the save kept: both test sites, the warheads in the character and its corpse, research and
-- recipes; and the two test sites True Nukes' on_init found, as nukeBuildings in its storage, read
-- through getGlobal; and no nuclear test counted, as the counting it was made without starts at
-- zero (#115).
probes.fixture = function()
  return {
    {1, function()
      local tn_storage = remote.call("True-Nukes Scripts", "getGlobal")
      local nuke_buildings = type(tn_storage) == "table" and tn_storage.nukeBuildings and #tn_storage.nukeBuildings or 0
      local counted = 0
      for _, packs in pairs(type(tn_storage) == "table" and tn_storage.nuclearTests or {}) do
        for _, n in pairs(packs) do counted = counted + n end
      end
      local sites = fixture_sites()
      local n_site, n_fusion = #sites["nuclear-test-site"], #sites["fusion-test-site"]
      local in_characters, in_corpses = 0, 0
      local characters = surface().find_entities_filtered{type = "character"}
      for _, c in pairs(characters) do in_characters = in_characters + c.get_item_count("TN-warhead-20--1") end
      local corpses = surface().find_entities_filtered{type = "character-corpse"}
      for _, c in pairs(corpses) do
        in_corpses = in_corpses + c.get_inventory(defines.inventory.character_corpse).get_item_count("TN-warhead-20--1")
      end
      local researched, techs = 0, 0
      for _, t in pairs(game.forces.player.technologies) do
        if t.prototype.max_level ~= INFINITE then
          techs = techs + 1
          if t.researched then researched = researched + 1 end
        end
      end
      local recipes = 0
      for _, r in pairs(game.forces.player.recipes) do
        if r.enabled then recipes = recipes + 1 end
      end
      say("fixture sites", n_site, n_fusion, "characters", #characters, "warheads", in_characters,
        "corpses", #corpses, "warheads", in_corpses, "research", researched .. "/" .. techs,
        "recipes", recipes, "nuclear tiles", nuclear_tiles(), "nukeBuildings", nuke_buildings, "tests counted", counted)
      finish(n_site == 1 and n_fusion == 1 and in_characters == 3 and in_corpses == 3
        and researched == 200 and techs == 200 and recipes == 355 and nuke_buildings == 2 and counted == 0,
        "both test sites, 3 + 3 warheads, 200 of 200 finite research and 355 recipes kept, on_init found 2 nukeBuildings, and no test counted")
    end},
  }
end

-- A 20 t warhead in the fixture's nuclear-test-site detonates. Every character is moved 440 tiles
-- from the site first: a blast near the only character ended the runs measured under #13.
probes.fixturesite = function()
  local building, before
  return {
    {1, function()
      building = fixture_sites()["nuclear-test-site"][1]
      if not building then return finish(false, "no nuclear-test-site in the fixture") end
      local away = {x = building.position.x + 440, y = building.position.y}
      generate(away, 1)
      for _, c in pairs(surface().find_entities_filtered{type = "character"}) do
        say("moved character", c.teleport(away))
      end
      before = nuclear_tiles()
      say("nuclear tiles before", before)
      say("inserted", "TN-warhead-20--1", building.insert{name = "TN-warhead-20--1", count = 1})
    end},
    {1800, function()
      local effects, crater = effects_named("Atomic Weapon hit 20t"), nuclear_tiles()
      say("site valid", building.valid, "effects", effects, "nuclear tiles", crater)
      finish(before == FIXTURE_NUCLEAR_TILES and effects > 0 and crater > before, "detonated and nuclear tiles rose from " .. FIXTURE_NUCLEAR_TILES)
    end},
  }
end

-- Research on a second Continued save (#158), loaded with --test-save: californium-processing
-- researched and the five below not. The mod is new to a Continued save, so its migrations all run
-- on it, and the 0_3_0_extra.lua that #36 deleted granted californium-weapons there from
-- californium-processing. It also granted each of the first four below from the one after it, so a
-- save with any of the five researched could not show that grant. Passes if all six are as the save
-- has them.
local CALIFORNIUM_UNRESEARCHED = {"californium-weapons", "compact-californium-weapons",
  "compact-full-fission-weapons", "fusion-weapons", "compact-fusion-weapons"}

probes.californium = function()
  return {
    {1, function()
      local technologies = game.forces.player.technologies
      local kept = technologies["californium-processing"].researched
      say("californium-processing researched", kept)
      for _, name in ipairs(CALIFORNIUM_UNRESEARCHED) do
        local researched = technologies[name].researched
        say(name, "researched", researched)
        kept = kept and not researched
      end
      finish(kept, "californium-processing researched and the five after it not, as in the save")
    end},
  }
end

-- Blast damage to rails and flying vehicles (#24), through chunk_loaded in
-- true-nukes-refreshed/scripts/blast-system.lua, with a flat damage D: init_blast 0 and a
-- blast_min_damage of D give every entity D, whatever its distance. damage_entity then rolls
-- math.random(d/2, 2d) on d = D, D/10 for a rail or D/2 for a vehicle with no collision layers.
-- With D = 40 an unreduced hit takes 20 to 80 and a rail's 2 to 8, so one hit tells them apart; a
-- flying vehicle's 10 to 40 overlaps, so vehicles are averaged. Then a stone wall at half health
-- (#37): its explosion resistance must be a flat 10 and 30%; hits rolled below 10 must leave its
-- health unchanged rather than heal it; hits rolled at r from 20 to 80 must each lose
-- (r - 10) * 0.7; and the wall must still stand after both. Last a resistant test tree at half
-- health (#38), through damage_entity's tree branch: hits whose halved roll is below its flat 10
-- must leave its health unchanged, and its growth stage too from full health; hits at a halved roll
-- r from 11 to 88 must each lose (r - 10) * 0.5.
local RAIL_TYPES = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail",
  "legacy-straight-rail", "legacy-curved-rail", "rail-ramp", "elevated-straight-rail",
  "elevated-curved-rail-a", "elevated-curved-rail-b", "elevated-half-diagonal-rail"}
-- Entity types with "rail" in the name that are not rails (2.1.24): the signals, the elevated rails'
-- supports and the rails' corpse type. Any other such type fails the probe until it is put in one
-- of the two lists, and in rail_types in true-nukes-refreshed/scripts/blast-system.lua if a rail.
local NOT_RAIL_TYPES = {["rail-signal"] = true, ["rail-chain-signal"] = true, ["rail-support"] = true,
  ["rail-remnants"] = true}

probes.blastdamage = function()
  local D, HITS = 40, 40
  local function chunk_of(pos) return {x = math.floor(pos.x / 32) * 32, y = math.floor(pos.y / 32) * 32} end

  -- Hit an entity alone in its chunk n times with a flat damage d (default D), setting its health
  -- to start_health (default max_health) before each hit; return each hit's loss. Stops early if a
  -- hit destroys the entity, so the caller can check entity.valid.
  local function losses(entity, n, d, start_health)
    local c = chunk_of(entity.position)
    local struct = {fireball_r = 0, init_blast = 0, blast_min_damage = d or D}
    local area = {area = {{c.x, c.y}, {c.x + 32, c.y + 32}}}
    start_health = start_health or entity.max_health
    local out = {}
    for i = 1, n do
      entity.health = start_health
      blast_system.chunk_loaded(struct, surface().index, {x = c.x - 64, y = c.y - 64}, area, c.x, c.y, true, 1e12,
        "player", nil, {})
      if not entity.valid then break end
      out[i] = start_health - entity.health
    end
    return out
  end

  local function spot(i)
    local pos = {x = i * 64 + 16, y = 1000 + 16}
    generate(pos, 1)
    local c = chunk_of(pos)
    for _, e in pairs(surface().find_entities({{c.x, c.y}, {c.x + 32, c.y + 32}})) do
      if e.type ~= "character" then e.destroy() end
    end
    return pos
  end

  return {
    {1, function()
      local ok, i = true, 0
      -- Every entity type the game knows with "rail" in it must be in RAIL_TYPES or NOT_RAIL_TYPES.
      local listed = {}
      for _, t in pairs(RAIL_TYPES) do listed[t] = true end
      local seen = {}
      for _, p in pairs(prototypes.entity) do
        if string.match(p.type, "rail") then seen[p.type] = (seen[p.type] or 0) + 1 end
      end
      local seen_list, unlisted = {}, {}
      for t, n in pairs(seen) do
        seen_list[#seen_list + 1] = t .. "=" .. n
        if not (listed[t] or NOT_RAIL_TYPES[t]) then unlisted[#unlisted + 1] = t end
      end
      table.sort(seen_list)
      table.sort(unlisted)
      say("rail-like types present", table.concat(seen_list, " "))
      if #unlisted > 0 then
        say("rail-like types in neither list", table.concat(unlisted, " "))
        ok = false
      end

      local tested = 0
      for _, t in pairs(RAIL_TYPES) do
        local names = {}
        for name, p in pairs(prototypes.entity) do if p.type == t then names[#names + 1] = name end end
        table.sort(names)
        if #names == 0 then say("rail", t, "no prototype in this game") end
        for _, name in pairs(names) do
          i = i + 1
          -- Without Space Age the elevated rails and the ramp are dummy-* prototypes the game refuses
          -- to place; they are reported, not counted.
          local created, e = pcall(surface().create_entity, {name = name, position = spot(i), force = "player"})
          if not (created and e and e.valid) then
            say("rail", t, name, "cannot be placed", string.match(name, "^dummy%-") and "(dummy)" or "NOT A DUMMY")
            if not string.match(name, "^dummy%-") then ok = false end
          else
            local l = losses(e, 10)
            local max = math.max(table.unpack(l))
            local reduced = max <= D / 5
            say("rail", t, name, "health", e.max_health, "losses", table.concat(l, ","), reduced and "reduced" or "FULL")
            if not reduced then ok = false end
            tested = tested + 1
          end
        end
      end
      if tested == 0 then ok = false end

      local mean = {}
      for _, name in pairs({"tn-probe-car", "tn-probe-flying-car"}) do
        i = i + 1
        local e = surface().create_entity{name = name, position = spot(i), force = "player"}
        local l = losses(e, HITS)
        local sum = 0
        for _, v in pairs(l) do sum = sum + v end
        mean[name] = sum / HITS
        say("vehicle", name, "layers", table_size(e.prototype.collision_mask.layers),
          "mean loss", string.format("%.1f", mean[name]), "over", HITS, "hits")
      end
      -- Unreduced mean is 1.25 D = 50 and halved 0.625 D = 25; split at 37.5.
      local split = 0.9375 * D
      if not (mean["tn-probe-car"] > split and mean["tn-probe-flying-car"] < split) then ok = false end

      -- A stone wall's explosion resistance is a flat 10 and 30% (2.1.24), so a hit rolled at r
      -- takes (r - 10) * 0.7, and one at or below 10 nothing (#37). The wall starts damaged so that
      -- a hit that healed it would show: health above max_health is clamped.
      i = i + 1
      local wall = surface().create_entity{name = "stone-wall", position = spot(i), force = "player"}
      local wall_res = wall.prototype.resistances.explosion
      -- The hits below and the pass message assume a flat 10 and 30%. The percent is a single float.
      local res_ok = wall_res.decrease == 10 and math.abs(wall_res.percent - 0.3) < 1e-6
      say("wall explosion resistance decrease", wall_res.decrease, "percent", wall_res.percent,
        res_ok and "as expected" or "NOT 10 AND 30%")
      if not res_ok then ok = false end
      local start_health = wall.max_health / 2
      -- Report whether the wall still stands after a set of hits. If it does not, losses stopped early.
      local function standing(after)
        say("wall valid after " .. after .. " hits", wall.valid)
        return wall.valid
      end
      -- damage_entity rolls math.random(d / 2, d * 2) on a flat damage d. WEAK rolls entirely below
      -- the flat 10, STRONG entirely above it.
      local function roll_range(d) return d / 2, d * 2 end
      local WEAK, STRONG = 4, 40
      local weak_lo, weak_hi = roll_range(WEAK)
      local weak = losses(wall, HITS, WEAK, start_health)
      local weak_ok = true
      for _, v in pairs(weak) do if v ~= 0 then weak_ok = false end end
      say("wall weak hits (rolls " .. weak_lo .. "-" .. weak_hi .. ") losses", table.concat(weak, ","),
        weak_ok and "unchanged" or "CHANGED")
      if not weak_ok then ok = false end
      -- A hit at or below the flat resistance must not destroy the wall either.
      if not standing("weak") then
        return finish(false, "a stone wall was destroyed by hits below its flat explosion resistance")
      end
      -- Each strong loss must be (r - 10) * 0.7 for a whole r in STRONG's roll range.
      local lo, hi = roll_range(STRONG)
      local strong = losses(wall, HITS, STRONG, start_health)
      local strong_ok, shown = true, {}
      for k, v in pairs(strong) do
        local r = v / (1 - wall_res.percent) + wall_res.decrease
        -- Health and the resistance are single floats, so r is whole only to about 1e-5.
        local whole = math.abs(r - math.floor(r + 0.5)) < 1e-3
        if not (whole and r >= lo - 1e-3 and r <= hi + 1e-3) then strong_ok = false end
        shown[k] = string.format("%.1f", v)
      end
      say("wall strong hits (rolls " .. lo .. "-" .. hi .. ") losses", table.concat(shown, ","),
        strong_ok and "as expected" or "WRONG")
      if not strong_ok then ok = false end
      -- No strong hit can take the wall from half health to nothing.
      if not standing("strong") then
        return finish(false, "a stone wall was destroyed by hits it should have survived")
      end

      -- The probe mod's tn-probe-tree has a flat 10 and 50% explosion resistance and 1000 health
      -- (#38). damage_entity's tree branch rolls math.random(d / 8, d) / 2 on a flat damage d, so a
      -- hit at a halved roll r takes (r - 10) * 0.5, and one at or below 10 nothing. The tree starts
      -- at half health, so a hit that healed it would show, and no hit can kill it.
      i = i + 1
      local tree = surface().create_entity{name = "tn-probe-tree", position = spot(i)}
      local tree_res = tree.prototype.resistances.explosion
      local tree_res_ok = tree_res.decrease == 10 and math.abs(tree_res.percent - 0.5) < 1e-6
      say("tree explosion resistance decrease", tree_res.decrease, "percent", tree_res.percent,
        tree_res_ok and "as expected" or "NOT 10 AND 50%")
      if not tree_res_ok then ok = false end
      local tree_health = tree.max_health / 2
      local function tree_rolls(d) return d / 16, d / 2 end
      -- TREE_WEAK's halved rolls, 1 to 8, are all below the flat 10; TREE_STRONG's, 11 to 88, all above.
      local TREE_WEAK, TREE_STRONG = 16, 176
      local stage = tree.tree_stage_index
      local tw_lo, tw_hi = tree_rolls(TREE_WEAK)
      local tree_weak = losses(tree, HITS, TREE_WEAK, tree_health)
      local tree_weak_ok = tree.valid and #tree_weak == HITS
      for _, v in pairs(tree_weak) do if v ~= 0 then tree_weak_ok = false end end
      say("tree weak hits (rolls " .. tw_lo .. "-" .. tw_hi .. ") losses", table.concat(tree_weak, ","),
        tree_weak_ok and "unchanged" or "CHANGED")
      if not tree_weak_ok then ok = false end
      -- A hit at or below the flat resistance must not destroy the tree. If one did, the next
      -- losses would read a destroyed entity, so the probe ends here with a FAIL instead.
      local destroyed = "a resistant tree was destroyed by hits below its flat explosion resistance"
      if not tree.valid then return finish(false, destroyed) end
      -- The tree branch works the stage out from health after every hit it survives, so a tree set
      -- to half health changes stage even on a hit that takes nothing. At full health a hit that
      -- takes nothing must keep the stage.
      tree.tree_stage_index = stage
      local full = losses(tree, HITS, TREE_WEAK)
      if not tree.valid then return finish(false, destroyed) end
      local stage_ok = #full == HITS and tree.tree_stage_index == stage
      for _, v in pairs(full) do if v ~= 0 then stage_ok = false end end
      say("tree weak hits at full health: stage", stage, "->", tree.tree_stage_index,
        stage_ok and "unchanged" or "CHANGED")
      if not stage_ok then ok = false end
      local ts_lo, ts_hi = tree_rolls(TREE_STRONG)
      local tree_strong = losses(tree, HITS, TREE_STRONG, tree_health)
      local tree_strong_ok, tree_shown = tree.valid and #tree_strong == HITS, {}
      for k, v in pairs(tree_strong) do
        local r = v / (1 - tree_res.percent) + tree_res.decrease
        -- A halved roll is a whole or half number; health is a single float.
        local half = math.abs(2 * r - math.floor(2 * r + 0.5)) < 1e-3
        if not (half and r >= ts_lo - 1e-3 and r <= ts_hi + 1e-3) then tree_strong_ok = false end
        tree_shown[k] = string.format("%.1f", v)
      end
      say("tree strong hits (rolls " .. ts_lo .. "-" .. ts_hi .. ") losses", table.concat(tree_shown, ","),
        tree_strong_ok and "as expected" or "WRONG")
      if not tree_strong_ok then ok = false end

      finish(ok, "every rail-like type is listed, every rail type takes a tenth of the blast; a vehicle with no collision layers takes half, an ordinary one all; a stone wall loses nothing to a hit below its flat resistance and (r - 10) * 0.7 to one above; a resistant tree loses nothing to a hit below its flat resistance and keeps its stage, and loses (r - 10) * 0.5 to one above")
    end},
  }
end

-- Blast and heat damage by the shell's quality (#191). Each case runs on a lab surface of its own,
-- and each is compared with the normal one of its kind: the same targets at the same places, so
-- distance cancels out, and 2400 of each kind, so the random factor averages out to about 1 %. A
-- legendary shell, and a remote call given legendary, must do 2.5 times the damage, and an uncommon
-- 20 t shell 1.3 times, within TOLERANCE; a remote call with no quality, or a name no quality has,
-- must do the normal shell's. Blast and heat are read on targets that take only explosion or only
-- fire damage. A 20 t shell's heat is read as it hits, before its fires burn.
--
-- - 20 t: the cannon shell, on a row of targets out past the heat's and the blast's radius as well:
--   both must reach as far at either quality.
-- - Craters: a 20 t shell's vary by some 15 tiles at one quality, so the average of CRATERS normal
--   ones and as many legendary ones must be within 10 tiles of each other.
-- - Thermobaric: the cannon shell, whose fire must hit buildings for 100, as many times as the
--   normal shell's, and a vehicle for 20, 40 physical and 80, all times the multiplier and nothing
--   else.
-- - 100 kt: on the optimised path, in chunks that exist, and then in one the stored record is given
--   through chunk_loaded, as on_chunk_generated does.
-- - A thermobaric record without the fire multiplier, as an older save holds, must run as normal.
-- - Capsule: a thermobaric one, thrown from the player's cursor, as in play, so that it is the item
--   that hands on its quality (#195).
local QUALITY_KINDS = {
  ["20t"] = {shell = "cannon-shell-atomic-20t", at = 60, row = 640, chunks = 21, measured = {"blast", "heat"}, remote = "atomicWeaponHit",
    args = {5, 10, 20, 30, 500, 320, 600, 180, 150, 30020, 0.5, true, true}},
  thermobaric = {shell = "cannon-shell-thermobaric-1", at = 8, chunks = 2, vehicle = true, measured = {"blast"}, remote = "thermobaricWeaponHit",
    args = {3, 30, 20, 30, 15}},
  capsule = {thrown = "capsule-thermobaric-1", at = 8, chunks = 2, measured = {"blast"}},
  crater = {shell = "cannon-shell-atomic-20t", chunks = 6, crater = true, measured = {}},
  ["100kt"] = {shell = "warhead-util-projectile-atomic-2-stage-100kt", at = 560, stored = true,
    measured = {"blast", "heat", "later_blast", "later_heat"}},
}
local CRATERS = 12
local QUALITY_TIMES = {uncommon = 1.3, legendary = 2.5}
local QUALITY_CASES = {
  {kind = "20t", quality = "normal"}, {kind = "20t", quality = "uncommon"}, {kind = "20t", quality = "legendary"},
  {kind = "20t", remote = true}, {kind = "20t", remote = true, quality = "legendary"},
  {kind = "thermobaric", quality = "normal"}, {kind = "thermobaric", quality = "legendary"},
  {kind = "thermobaric", remote = true}, {kind = "thermobaric", remote = true, quality = "legendary"},
  {kind = "thermobaric", remote = true, old_record = true},
  {kind = "thermobaric", remote = true, quality = "tn-no-such-quality"},
  {kind = "100kt", quality = "normal"}, {kind = "100kt", quality = "legendary"},
  {kind = "capsule", quality = "normal"}, {kind = "capsule", quality = "legendary"},
}
for _ = 1, CRATERS do
  for _, quality in pairs({"normal", "legendary"}) do QUALITY_CASES[#QUALITY_CASES + 1] = {kind = "crater", quality = quality} end
end
probes.qualitydamage = function()
  -- The targets of a kind stand PER_SPOT to a spot, on half the spots of a BLOCK by 2 * BLOCK
  -- block.
  local BLOCK, PER_SPOT, TOLERANCE, HEALTH = 20, 6, 0.2, 1000000
  local TARGETS = {blast = "tn-probe-blast-target", heat = "tn-probe-heat-target"}
  local by_surface = {}
  local check, passed = checker("qualitydamage")

  local function put(case, group, kind, x, y)
    local e = case.surface.create_entity{name = TARGETS[kind], position = {x = x + 0.5, y = y + 0.5}, force = "player"}
    group[kind][#group[kind] + 1] = e
  end
  -- A block of targets of both kinds, in turn, whose left edge is at x.
  local function block(case, x)
    local group = {blast = {}, heat = {}}
    for i = 0, BLOCK - 1 do
      for j = 0, 2 * BLOCK - 1 do
        for _ = 1, PER_SPOT do put(case, group, (i + j) % 2 == 0 and "blast" or "heat", x + i, j - BLOCK) end
      end
    end
    return group
  end
  local function lost(targets)
    local sum = 0
    for _, e in pairs(targets) do sum = sum + HEALTH - e.health end
    return sum
  end
  local function reach(targets)
    local far = 0
    for _, e in pairs(targets) do if e.health < HEALTH then far = math.max(far, e.position.x) end end
    return far
  end
  -- The player throws the case's capsule at the middle of its surface.
  local function throw(quality)
    for _, case in pairs(QUALITY_CASES) do
      local capsule = QUALITY_KINDS[case.kind].thrown
      if capsule and case.quality == quality then
        -- A character for each throw, so that a blast still running keeps its thrower on its own
        -- surface: this probe compares qualities alone, and blastsurface covers a thrower elsewhere.
        game.players[1].set_controller{type = defines.controllers.god}
        game.players[1].teleport({x = -15, y = 0}, case.surface)
        local p = player_with_character()
        p.character.destructible = false
        p.cursor_stack.set_stack{name = capsule, count = 1, quality = quality}
        p.use_from_cursor({x = 0, y = 0})
        check(not p.cursor_stack.valid_for_read, case.name, "thrown from the cursor")
      end
    end
  end
  local function heat_hit(case)
    case.heat = lost(case.block.heat)
    if case.row then case.heat_reach = reach(case.row.heat) end
  end

  -- Called as a shell hits, after True Nukes' own handler has done the heat.
  on_weapon_hit = function(index)
    local case = by_surface[index]
    if case then heat_hit(case) end
  end
  -- A thermobaric's fire comes with the blast wave, in single hits far above what burning ground
  -- does.
  on_target_damaged = function(event)
    local case = by_surface[event.entity.surface.index]
    if not case or event.original_damage_amount < 19 or event.damage_type.name == "explosion" then return end
    local kind = event.entity.type == "car" and "vehicle" or "building"
    local hit = kind .. " " .. event.damage_type.name .. " " .. string.format("%.0f", event.original_damage_amount)
    case.hits[hit] = (case.hits[hit] or 0) + 1
  end

  return {
    {1, function()
      if not script.active_mods["quality"] then
        finish(false, "this probe needs the quality mod: run port-probe.ps1 with -With quality")
        return
      end
      for i, case in pairs(QUALITY_CASES) do
        local kind = QUALITY_KINDS[case.kind]
        case.name = case.kind .. (case.remote and " remote " or " shell ") .. tostring(case.quality) .. (case.old_record and " old record" or "")
        case.hits = {}
        case.surface = game.create_surface("tn-quality-" .. i)
        case.surface.generate_with_lab_tiles = true
        if kind.stored then
          generate({x = kind.at + 16, y = 0}, 2, case.surface)
          generate({x = 0, y = 0}, 1, case.surface)
        else
          generate({x = 0, y = 0}, kind.chunks, case.surface)
        end
        by_surface[case.surface.index] = case
        case.block = kind.at and block(case, kind.at) or {blast = {}, heat = {}}
        if kind.row then
          case.row = {blast = {}, heat = {}}
          for x = 100, kind.row do put(case, case.row, x % 2 == 0 and "blast" or "heat", x, 0) end
        end
        if kind.vehicle then
          case.surface.create_entity{name = "tn-probe-target-car", position = {x = -12, y = 0}, force = "player"}
        end
      end
    end},
    {5, function()
      for _, case in pairs(QUALITY_CASES) do
        local kind = QUALITY_KINDS[case.kind]
        if case.remote then
          local args = {}
          for i, v in ipairs(kind.args) do args[i] = v end
          args[#args + 1] = case.quality
          remote.call("True-Nukes Scripts", kind.remote, case.surface.index, nil, {x = 0, y = 0}, table.unpack(args))
          heat_hit(case)
          if case.old_record then
            local held = remote.call("True-Nukes Scripts", "getGlobal")
            for _, wave in pairs(held.blastWaves) do
              if wave.s == case.surface.index then
                case.stripped = wave.fire_multiplier
                wave.fire_multiplier = nil
              end
            end
            remote.call("True-Nukes Scripts", "setGlobal", held)
          end
        elseif kind.shell then
          case.surface.create_entity{name = kind.shell, position = {x = -1, y = 0}, target = {x = 0, y = 0}, speed = 100,
            max_range = 1, force = "player", quality = case.quality}
        end
      end
      throw("normal")
    end},
    -- A second capsule waits for the first one's cooldown.
    {65, function() throw("legendary") end},
    {900, function()
      local normal, craters = {}, {[1] = 0, [2.5] = 0}
      local least, most = math.huge, 0
      -- Read before the stored records hit the chunks beside it.
      for _, case in pairs(QUALITY_CASES) do case.blast = lost(case.block.blast) end
      -- The stored records, given targets put down now, as in a chunk generated after the blast.
      for _, record in pairs(remote.call("True-Nukes Scripts", "getGlobal").optimisedNukes) do
        local case = by_surface[record.surface_index]
        if case then
          local kind = QUALITY_KINDS[case.kind]
          local later = block(case, kind.at + 32)
          for cx = math.floor(kind.at / 32) + 1, math.floor((kind.at + 32 + BLOCK) / 32) do
            for cy = -1, 0 do
              local x, y = cx * 32, cy * 32
              local area = {x = cx, y = cy, area = {{x, y}, {x + 32, y + 32}}}
              thermal_system.chunk_loaded(record, record.surface_index, record.position, x, y, area, false, "player", nil, {})
              blast_system.chunk_loaded(record, record.surface_index, record.position, area, x, y, false, 1e12, "player", nil, {})
            end
          end
          case.later_blast, case.later_heat = lost(later.blast), lost(later.heat)
        end
      end
      for _, case in pairs(QUALITY_CASES) do
        if case.row then case.blast_reach = reach(case.row.blast) end
        normal[case.kind] = normal[case.kind] or case
        local base = normal[case.kind]
        local want = QUALITY_TIMES[case.quality] or 1
        for _, what in pairs(QUALITY_KINDS[case.kind].measured) do
          local got, of = case[what] or 0, base[what] or 0
          check(of > 0 and math.abs(got / of - want) <= TOLERANCE * want / 2.5, case.name, what,
            string.format("%.0f, %.2f", got, got / of), "times normal, want", want)
        end
        if case.row then
          check(case.blast_reach == base.blast_reach and case.heat_reach == base.heat_reach and case.blast_reach > 100
            and case.heat_reach > 100, case.name, "blast reaches", case.blast_reach, "heat", case.heat_reach)
        end
        if QUALITY_KINDS[case.kind].crater then
          local tiles = case.surface.count_tiles_filtered{name = {"nuclear-crater", "nuclear-deep", "nuclear-shallow", "nuclear-high"}}
          craters[want] = craters[want] + tiles / CRATERS
          least, most = math.min(least, tiles), math.max(most, tiles)
        end
        if case.kind == "thermobaric" then
          local hits = {}
          for hit, n in pairs(case.hits) do hits[#hits + 1] = hit .. " x" .. n end
          table.sort(hits)
          local building = case.hits["building fire " .. 100 * want]
          case.buildings = building
          check(building and building == base.buildings and #hits == 4 and case.hits["vehicle fire " .. 20 * want] == 1
            and case.hits["vehicle physical " .. 40 * want] == 1 and case.hits["vehicle fire " .. 80 * want] == 1,
            case.name, "fire hits", table.concat(hits, ", "))
        end
        if case.old_record then check(case.stripped == 1, case.name, "took a fire multiplier of", case.stripped, "out") end
      end
      check(craters[1] > 0 and math.abs(craters[2.5] - craters[1]) <= 10, "20t crater tiles on average, normal", string.format("%.1f", craters[1]),
        "legendary", string.format("%.1f", craters[2.5]), "each from", least, "to", most)
      finish(passed(), "legendary does 2.5 times normal's blast and heat, as far out and with the same crater, by shell and remote call, and uncommon 1.3 times")
    end},
  }
end

-- What a vehicle's fire shield and its own health do to a blast's fire, by quality (#194).
--
-- - A full fire shield of each quality, in a tank, is hit by 12 thermobaric waves in one tick, and
--   in another tank by 6 nuclear flashes. In one tick the shield neither charges nor pays to
--   refill its own shield points, as it does in play, where burning ground alone can empty it. A
--   hit is stopped when it leaves no fire on the tank. A pass needs the number SHIELD_STOPS gives
--   for the quality.
-- - One thermobaric wave hits a car and a tank of each quality. The tank must take the extra 80
--   fire damage of a heavy vehicle, and the car must not, unless it has a full fire shield. Each
--   must be hit once.
--
-- Without the quality mod it tries normal quality alone.
local SHIELD_HITS = {wave = 12, flash = 6, extra = 1}
local SHIELD_STOPS = {
  normal = {wave = 4, flash = 2}, uncommon = {wave = 5, flash = 2}, rare = {wave = 6, flash = 3},
  epic = {wave = 7, flash = 3}, legendary = {wave = 10, flash = 5},
}
probes.fireshield = function()
  local cases, by_surface = {}, {}

  local function put_out(vehicle)
    local burning = false
    for _, sticker in pairs(vehicle.stickers or {}) do
      if sticker.name == "fire-sticker" then burning = true sticker.destroy() end
    end
    return burning
  end
  local function add(case, vehicle, x, vehicle_quality, shield_quality)
    case.surface = game.create_surface("tn-fireshield-" .. #cases + 1)
    case.surface.generate_with_lab_tiles = true
    generate({x = 0, y = 0}, 2, case.surface)
    case.vehicle = case.surface.create_entity{name = vehicle, position = {x = x, y = 0}, force = "player",
      quality = vehicle_quality}
    if shield_quality then
      case.shield = case.vehicle.grid.put{name = "fire-shield-equipment", quality = shield_quality}
      case.shield.shield, case.shield.energy = case.shield.max_shield, case.shield.max_energy
    end
    case.stopped, case.hits, case.extra = 0, 0, 0
    cases[#cases + 1] = case
    by_surface[case.surface.index] = case
  end
  local function wave(case)
    remote.call("True-Nukes Scripts", "thermobaricWeaponHit", case.surface.index, nil, {x = 0, y = 0}, 3, 30, 20, 30, 15)
  end
  local function count(case)
    if not put_out(case.vehicle) then case.stopped = case.stopped + 1 end
  end

  -- A wave does its explosion damage, then sets fire or not, then does 40 physical damage. The
  -- ground burning behind it can set fire too, so that is put out just before.
  on_target_damaged = function(event)
    local case = by_surface[event.entity.surface.index]
    if not case or not case.vehicle.valid or case.vehicle ~= event.entity then return end
    local kind, amount = event.damage_type.name, event.original_damage_amount
    if case.what == "wave" then
      if kind == "explosion" then put_out(case.vehicle) end
      if kind == "physical" and amount == 40 then count(case) end
    end
    if kind == "physical" and amount == 40 then case.hits = case.hits + 1 end
    if kind == "fire" and amount == 80 then case.extra = case.extra + 1 end
  end

  return {
    {1, function()
      for quality, stops in pairs(SHIELD_STOPS) do
        if prototypes.quality[quality] then
          for what, want in pairs(stops) do
            add({what = what, quality = quality, want = want}, "tank", what == "wave" and 12 or 40, nil, quality)
          end
          add({what = "extra", name = "car", quality = quality, want = 0}, "car", 12, quality)
          add({what = "extra", name = "tank", quality = quality, want = 1}, "tank", 12, quality)
        end
      end
      add({what = "extra", name = "car with a grid", quality = "normal", want = 0}, "tn-probe-grid-car", 12)
      add({what = "extra", name = "car with a fire shield", quality = "normal", want = 1}, "tn-probe-grid-car", 12, nil, "normal")
    end},
    {5, function()
      for _, case in pairs(cases) do
        for _ = 1, SHIELD_HITS[case.what] do
          if case.what ~= "flash" then
            wave(case)
          else
            remote.call("True-Nukes Scripts", "atomicWeaponHit", case.surface.index, nil, {x = 0, y = 0},
              0, 3, 3, 5, 75, 25, 90, 30, 20, 0, 0, false, false)
            count(case)
          end
        end
      end
    end},
    {150, function()
      local check, passed = checker("fireshield")
      for _, case in pairs(cases) do
        if case.what == "extra" then
          check(case.hits == 1 and case.extra == case.want, case.quality, case.name, "took the extra 80 fire damage", case.extra,
            "times, want", case.want, "in", case.hits, "hits, want 1")
        elseif case.what == "wave" then
          check(case.hits == SHIELD_HITS.wave and case.stopped == case.want, "a full", case.quality, "shield stopped", case.stopped,
            "of", case.hits, "thermobaric waves, want", case.want)
        else
          -- A flash that misses leaves no fire, so it counts as stopped, one more than wanted.
          check(case.stopped == case.want, "a full", case.quality, "shield stopped", case.stopped, "of", SHIELD_HITS.flash,
            "nuclear flashes, want", case.want)
        end
      end
      finish(passed(), "a better fire shield stops more fires, and a car is no heavy vehicle at any quality")
    end},
  }
end

-- What a large blast looks at (#196). A pass needs every type it skips to have no prototype with
-- health, the nine things put down that can be damaged to be found, and the six that cannot, of six
-- of the skipped types, not to be.
-- It calls find_targets itself, so it does not see whether the wave and the heat use it. If they
-- did not, a blast would do the same damage, only slower.
probes.blasttargets = function()
  return {{1, function()
    local check, passed = checker("blasttargets")
    local skipped = {}
    for _, type in pairs(blast_targets.undamageable) do skipped[type] = true end
    local healthy = {}
    for name, prototype in pairs(prototypes.entity) do
      if skipped[prototype.type] and prototype.get_max_health() > 0 then healthy[#healthy + 1] = name end
    end
    check(#healthy == 0, "skipped prototypes with health:", #healthy, table.concat(healthy, " "))

    local s = game.create_surface("tn-blasttargets")
    s.generate_with_lab_tiles = true
    generate({x = 0, y = 0}, 2, s)
    local function put(want, t)
      t.position = {x = 0, y = 0}
      local entity = s.create_entity(t)
      local found = false
      for _, target in pairs(blast_targets.find_targets(s, {{-5, -5}, {5, 5}})) do
        if target == entity then found = true end
      end
      check(entity and found == want, t.name, "found", found, "want", want)
      if entity then entity.destroy() end
    end
    for _, name in pairs{"steel-chest", "transport-belt", "straight-rail", "tank", "character", "tree-01", "big-rock",
      "medium-biter", "biter-spawner"} do
      put(true, {name = name, force = "player"})
    end
    put(false, {name = "assembling-machine-2-remnants", force = "player"})
    put(false, {name = "fire-flame", force = "player"})
    put(false, {name = "nuclear-smouldering-smoke-source", force = "player"})
    put(false, {name = "iron-ore", amount = 10})
    put(false, {name = "item-on-ground", stack = {name = "iron-plate"}})
    put(false, {name = "entity-ghost", inner_name = "steel-chest", force = "player"})
    finish(passed(), "a large blast looks at what it can damage, and not at wrecks, fires and the like")
  end}}
end

-- A blast whose thrower is on another surface (#215): LuaEntity.damage stops the game when its
-- source is not on the damaged entity's surface. Each kind of blast runs twice, on a lab surface of
-- its own: once with the thrower on another surface, and once with the thrower on the blast's. A
-- pass needs every target below hit or killed, with the thrower named as the cause, in both.
--
-- - thermobaric: the player throws a capsule and changes surface once the blast has begun, before
--   its wave reaches the targets. The other run is by remote call.
-- - nuclear: a 2 t blast by remote call.
-- - stored: a 100 kt projectile, whose thrower changes surface after it hits, and then a chunk
--   generated beside its crater, with targets in it.
--
-- hits lists the hits a target must take, by damage type and amount, "any" where the amount is
-- partly random. A target without them starts at 1 health and must die: the heat target of fire and
-- the blast target of the blast, as they take no other damage, the tree, and the chest in the
-- fireball.
--
-- Not covered: a thrower who no longer exists when a hit lands. The scripts then call damage without
-- a cause, as they did before.
local THROWERS = {"elsewhere", "here"}
local SURFACE_TARGETS = {
  thermobaric = {
    {name = "tank", at = {12, 0}, hits = {"explosion any", "fire 20", "physical 40", "fire 80"}},
    {name = "tn-probe-heat-target", at = {-12.5, 0.5}},
    {name = "tn-probe-blast-target", at = {0.5, 12.5}},
    {name = "tree-01", at = {0.5, -12.5}},
  },
  nuclear = {
    {name = "tank", at = {20, 0}, hits = {"fire any", "explosion any"}},
    {name = "tn-probe-heat-target", at = {-20.5, 0.5}},
    {name = "tn-probe-blast-target", at = {0.5, 20.5}},
    {name = "steel-chest", at = {2.5, 0.5}},
  },
  stored = {
    {name = "tn-probe-heat-target", at = {780.5, 10.5}},
    {name = "tn-probe-blast-target", at = {780.5, 20.5}},
  },
}
probes.blastsurface = function()
  local STORED_CHUNK, GENERATE = {x = 24, y = 0}, 900
  local check, passed = checker("blastsurface")
  local cases, by_surface, player_case = {}, {}, nil

  local function put_targets(case)
    for _, want in pairs(SURFACE_TARGETS[case.kind]) do
      local entity = case.surface.create_entity{name = want.name, position = want.at, force = "enemy"}
      if not want.hits then entity.health = 1 end
      case.targets[entity.unit_number or want.name] = {want = want, hits = {}}
    end
  end
  local function target_of(entity)
    local case = by_surface[entity.surface.index]
    return case and case.targets[entity.unit_number or entity.name], case
  end
  on_target_damaged = function(event)
    local target, case = target_of(event.entity)
    if target and event.cause and event.cause == case.thrower then
      target.hits[event.damage_type.name .. " any"] = true
      target.hits[event.damage_type.name .. " " .. string.format("%.0f", event.original_damage_amount)] = true
    end
  end
  on_target_died = function(event)
    local target, case = target_of(event.entity)
    if target then target.killer = event.cause == case.thrower and "the thrower" or event.cause and event.cause.name or "no one" end
  end

  local function leave_during_blast()
    local case = player_case
    if case.left then return end
    for _, wave in pairs(remote.call("True-Nukes Scripts", "getGlobal").blastWaves) do
      if wave.s == case.surface.index then
        case.left = wave.r
        game.players[1].teleport({x = 0, y = 0}, case.other)
        check(case.thrower.valid and case.thrower.surface == case.other and wave.r < 11, case.name,
          "the player left with the wave at", wave.r)
      end
    end
  end

  local steps = {
    {1, function()
      for _, kind in pairs({"thermobaric", "nuclear", "stored"}) do
        for _, where in pairs(THROWERS) do
          local case = {kind = kind, where = where, name = kind .. ", thrower " .. where, targets = {}}
          for _, name in pairs({"surface", "other"}) do
            case[name] = game.create_surface("tn-blastsurface-" .. kind .. "-" .. where .. "-" .. name)
            case[name].generate_with_lab_tiles = true
            generate({x = 0, y = 0}, 2, case[name])
          end
          if kind == "stored" then
            generate({x = 600, y = 0}, 1, case.surface)
          else
            put_targets(case)
          end
          if kind == "thermobaric" and where == "elsewhere" then
            player_case = case
            game.players[1].teleport({x = -20, y = 0}, case.surface)
            case.thrower = player_with_character().character
          else
            local on = (where == "here" or kind == "stored") and case.surface or case.other
            case.thrower = on.create_entity{name = "character", position = {x = kind == "stored" and 600 or 30, y = 0},
              force = "player"}
          end
          case.thrower.destructible = false
          by_surface[case.surface.index] = case
          cases[#cases + 1] = case
        end
      end
    end},
    {5, function()
      for _, case in pairs(cases) do
        local at = {x = 0, y = 0}
        if case == player_case then
          local p = game.players[1]
          p.cursor_stack.set_stack{name = "capsule-thermobaric-1", count = 1}
          p.use_from_cursor(at)
          check(not p.cursor_stack.valid_for_read, case.name, "capsule thrown from the cursor")
        elseif case.kind == "thermobaric" then
          remote.call("True-Nukes Scripts", "thermobaricWeaponHit", case.surface.index, case.thrower, at, 3, 30, 20, 30, 15)
        elseif case.kind == "nuclear" then
          remote.call("True-Nukes Scripts", "atomicWeaponHit", case.surface.index, case.thrower, at, 0, 5, 5, 15, 125, 50, 150,
            100, 50, 1302, 3, true, true)
        else
          case.surface.create_entity{name = "warhead-util-projectile-atomic-2-stage-100kt", position = {x = -1, y = 0},
            target = at, speed = 100, max_range = 1, force = "player", source = case.thrower}
        end
      end
    end},
    {60, function()
      for _, case in pairs(cases) do
        if case.kind == "stored" and case.where == "elsewhere" then
          check(case.thrower.teleport({x = 0, y = 0}, case.other), case.name, "the thrower left after the hit")
        end
      end
    end},
    {GENERATE, function()
      for _, case in pairs(cases) do
        if case.kind == "stored" then
          local kept = false
          for _, record in pairs(remote.call("True-Nukes Scripts", "getGlobal").optimisedNukes) do
            if record.surface_index == case.surface.index then kept = record.source == case.thrower end
          end
          check(kept, case.name, "is kept with its thrower")
          check(not case.surface.is_chunk_generated(STORED_CHUNK), case.name, "the chunk is not there before")
          put_targets(case)
          generate({x = STORED_CHUNK.x * 32 + 16, y = 16}, 0, case.surface)
          check(case.surface.is_chunk_generated(STORED_CHUNK), case.name, "chunk generated")
        end
      end
    end},
    {GENERATE + 5, function()
      check(player_case.left, player_case.name, "the player left during the blast")
      for _, case in pairs(cases) do
        for _, target in pairs(case.targets) do
          if target.want.hits then
            local missing = {}
            for _, hit in pairs(target.want.hits) do
              if not target.hits[hit] then missing[#missing + 1] = hit end
            end
            check(#missing == 0, case.name, target.want.name, "took", #target.want.hits - #missing, "of", #target.want.hits,
              "hits from the thrower", #missing > 0 and "missing " .. table.concat(missing, ", ") or "")
          else
            check(target.killer == "the thrower", case.name, target.want.name, "killed by", target.killer or "nothing")
          end
        end
      end
      finish(passed(), "a blast hits and kills with its thrower named, on the blast's surface or another")
    end},
  }
  for tick = 6, 200 do steps[#steps + 1] = {tick, leave_during_blast} end
  return steps
end

-- The crater tiles water can fill, each with what clearAllCraters (true-nukes-refreshed/control.lua)
-- turns it into: the deep ones into deepwater, the crater ones into water, the shallow one into
-- water-shallow. These are the tiles the water healing in true-nukes-refreshed/scripts/water-system.lua
-- (craterTypes0) fills, so they are the ones clearAllCraters restores.
local fillable = {"nuclear-deep", "nuclear-deep-shallow-fill", "nuclear-deep-fill", "nuclear-crater",
  "nuclear-crater-shallow-fill", "nuclear-shallow"}
-- The tiles a blast leaves that are permanent: water never fills them, so the healing and
-- clearAllCraters both leave them. nuclear-high is the raised rim. nuclear-ground is the base game's
-- scorched ground, which true-nukes-refreshed/scripts/crater-system.lua writes around the crater and
-- under the rim; water-system.lua treats it as height 0 (it is not in waterDepths), like any land tile.
local permanent = {"nuclear-high", "nuclear-ground"}

local function tile_census(area)
  local parts, fillable_total, permanent_counts = {}, 0, {}
  for _, name in pairs(fillable) do
    local n = surface().count_tiles_filtered{area = area, name = name}
    parts[#parts + 1] = name .. "=" .. n
    fillable_total = fillable_total + n
  end
  for _, name in pairs(permanent) do
    permanent_counts[name] = surface().count_tiles_filtered{area = area, name = name}
    parts[#parts + 1] = name .. "=" .. permanent_counts[name] .. "(permanent)"
  end
  return fillable_total, permanent_counts, table.concat(parts, " ")
end

-- A 20 t blast at the edge of a pond, so water runs into part of the crater and leaves both empty
-- and filled crater tiles. Then clearAllCraters through the remote interface. A pass needs crater
-- tiles before, nuclear-crater-shallow-fill among them, and none of the fillable kinds after; and
-- every permanent kind present before and its count unchanged after.
probes.craters = function()
  local area = {{-60, -60}, {60, 60}}
  return {
    {1, function()
      player_with_character()
      generate({x = 0, y = 0}, 3)
      local water = {}
      for x = 3, 30 do for y = -30, 30 do water[#water + 1] = {name = "water", position = {x, y}} end end
      surface().set_tiles(water)
      detonate("-atomic-20t", {x = 0, y = 0})
    end},
    {1800, function()
      local before, permanent_before, census = tile_census(area)
      say("before", before, census)
      local shallow_fill = surface().count_tiles_filtered{area = area, name = "nuclear-crater-shallow-fill"}
      local ok, err = pcall(remote.call, "True-Nukes Scripts", "clearAllCraters", surface())
      say("clearAllCraters", ok, err or "")
      local after, permanent_after, census_after = tile_census(area)
      say("after", after, census_after)
      local kept = true
      for _, name in pairs(permanent) do
        if permanent_before[name] == 0 or permanent_after[name] ~= permanent_before[name] then kept = false end
      end
      finish(ok and before > 0 and shallow_fill > 0 and after == 0 and kept,
        "clearAllCraters restored every fillable crater tile, nuclear-crater-shallow-fill included, "
        .. "and left nuclear-high and nuclear-ground as they were")
    end},
  }
end

-- Landfill on the crater tiles (#112), placed as a player places it: from the cursor, which checks
-- the item's tile_condition. One tile of each fillable crater kind, one of base water and one of
-- base water-wube, in a row in the character's reach on a lab-tile surface of its own. water-wube
-- is a water tile, so landfill's condition allows it, but it is not on landfill's tile_condition:
-- only that list refuses it. A pass needs each target to be its own tile before the build, then
-- the crater tiles and water to be landfill, and water-wube refused and unchanged.
-- Then a real crater: a 20 t blast at the edge of a pond on the default surface, as the craters
-- probe makes, since on lab tiles the same blast left only nuclear-shallow. A disc of deepwater
-- at the blast point, which the craters probe does not lay, gives nuclear-deep (#124). Of each
-- crater kind the blast left, one tile takes landfill from the cursor, the character moved
-- beside it first, and another, the one farthest from water, gets a landfill ghost, which
-- construction robots from a roboport beside the crater build; nuclear-crater-shallow-fill's ghost
-- has a second roboport, on the buildable spot nearest it that the search finds (#126). A pass
-- also needs the character alive at the crater step, nuclear-deep among the kinds, every one of
-- those tiles to be landfill, each cursor build allowed and its tile landfill right after it,
-- each ghost's landfill built by a robot over a crater tile, not over water the crater filled to,
-- and the second roboport and its chest on neither of nuclear-crater-shallow-fill's two tiles.
-- The two deep fill kinds had no tile at the crater step in the runs for #124, so only the row
-- tests them.
probes.landfill = function()
  local targets = {}
  for _, name in pairs(fillable) do targets[#targets + 1] = {name = name, takes = true} end
  targets[#targets + 1] = {name = "water", takes = true}
  targets[#targets + 1] = {name = "water-wube", takes = false}
  -- Target i is the tile at (column(i), 0), within the character's build distance of 10.
  local function column(i) return i + 1 end
  local crater_at = {x = 0, y = 0}
  local crater_area = {{crater_at.x - 60, crater_at.y - 60}, {crater_at.x + 60, crater_at.y + 60}}
  return {
    {1, function()
      local lab = game.create_surface("tn-port-probe-landfill")
      lab.generate_with_lab_tiles = true
      generate({x = 0, y = 0}, 1, lab)
      local tiles = {}
      for i, t in pairs(targets) do tiles[#tiles + 1] = {name = t.name, position = {column(i), 0}} end
      lab.set_tiles(tiles)
      local p = player_with_character()
      p.teleport({0, 0}, lab)
      p.cursor_stack.set_stack{name = "landfill", count = 100}
    end},
    {2, function()
      local p = game.players[1]
      local right = 0
      for i, t in pairs(targets) do
        local pos = {x = column(i) + 0.5, y = 0.5}
        local before = p.surface.get_tile(column(i), 0).name
        local can_build = p.can_build_from_cursor{position = pos, terrain_building_size = 1}
        p.build_from_cursor{position = pos, terrain_building_size = 1}
        local now = p.surface.get_tile(column(i), 0).name
        say("landfill on", t.name, "tile before", before, "can build", can_build, "tile now", now)
        local expected = t.takes and "landfill" or t.name
        if before == t.name and can_build == t.takes and now == expected then right = right + 1 end
      end
      storage.landfill_row = right == #targets
      say("row", right, "of", #targets, "as expected")
    end},
    {3, function()
      generate(crater_at, 3)
      local water = {}
      for x = 3, 30 do for y = -30, 30 do water[#water + 1] = {name = "water", position = {x, y}} end end
      -- Within its inner radius of 5, a 20 t crater lowers a tile at most to shallow but keeps a
      -- deeper one, so deepwater at its centre comes out as nuclear-deep (#124); the disc stops
      -- short of the pond at x = 3.
      for x = -2, 2 do
        for y = -2, 2 do
          if x * x + y * y <= 4 then water[#water + 1] = {name = "deepwater", position = {x, y}} end
        end
      end
      surface().set_tiles(water)
      detonate("-atomic-20t", crater_at)
    end},
    -- Early, while water has filled little of the crater, so that robots reach each ghost before
    -- its tile turns to water; the ghost on the tile farthest from water is the other half of
    -- that (#126).
    {600, function()
      local lab = game.surfaces["tn-port-probe-landfill"]
      local p = game.players[1]
      local s = surface()
      -- The roboport's 100 MJ buffer is filled once here; it has no electric network.
      local port_at = s.find_non_colliding_position("roboport", crater_at, 100, 1)
      local port = s.create_entity{name = "roboport", position = port_at, force = "player"}
      port.energy = 100000000
      port.insert{name = "construction-robot", count = 10}
      local chest = s.create_entity{name = "storage-chest",
        position = s.find_non_colliding_position("storage-chest", port_at, 10, 1), force = "player"}
      chest.insert{name = "landfill", count = 50}
      say("roboport at", port_at.x, port_at.y, "storage chest", chest.valid)
      -- Of each kind, the ghost goes on the tile farthest from water, and the cursor's on another.
      -- The crater's fast refill, fastFill, moves a tile a step only from a higher neighbour. Every
      -- kind's last step to water is from depth -1, which only a 4-neighbour at depth 0 pushes,
      -- one of the four of waterInCraterGoingOutDepth0Only
      -- (true-nukes-refreshed/scripts/water-system.lua). Water so spreads one tile at a time, and
      -- the farther a tile is from it, the more steps water takes to arrive, whatever the tile's
      -- kind (#126). The search reaches 20 tiles past the crater area, so that a tile near the
      -- area's edge is measured against water just outside it too; 20 is a margin chosen, not
      -- derived. Water's positions are copied out once, as each crater tile is measured against
      -- every water tile.
      local water_area = {{crater_area[1][1] - 20, crater_area[1][2] - 20},
        {crater_area[2][1] + 20, crater_area[2][2] + 20}}
      local water = s.find_tiles_filtered{area = water_area,
        name = {"deepwater", "water", "water-shallow", "water-mud"}}
      say("water tiles near the crater", #water)
      local wx, wy = {}, {}
      for i, w in pairs(water) do wx[i], wy[i] = w.position.x, w.position.y end
      local cursor, ghosts = {}, {}
      for _, name in pairs(fillable) do
        local found = s.find_tiles_filtered{area = crater_area, name = name}
        say("crater", name, #found)
        if #found >= 2 then
          -- Of tiles as far from water, the one nearer the roboport, which its robots reach sooner.
          local farthest, farthest_d2, farthest_port = 1, -1, math.huge
          for i, tile in pairs(found) do
            local tx, ty = tile.position.x, tile.position.y
            local d2 = math.huge
            for j = 1, #wx do
              local dw = (tx - wx[j]) ^ 2 + (ty - wy[j]) ^ 2
              if dw < d2 then d2 = dw end
            end
            local port_d2 = (tx - port_at.x) ^ 2 + (ty - port_at.y) ^ 2
            if d2 > farthest_d2 or (d2 == farthest_d2 and port_d2 < farthest_port) then
              farthest, farthest_d2, farthest_port = i, d2, port_d2
            end
          end
          say("ghost on", name, "at", found[farthest].position.x, found[farthest].position.y,
            "squared distance to water", farthest_d2)
          ghosts[#ghosts + 1] = {name = name, position = found[farthest].position}
          cursor[#cursor + 1] = {name = name, position = found[farthest == 1 and 2 or 1].position}
        end
      end
      -- nuclear-crater-shallow-fill lies beside the water, so even its farthest tile is a few tiles
      -- from it, and 4 of 100 runs lost that ghost to the refill with the one roboport (#126). A
      -- second roboport with its own robots, and a chest of landfill beside it, go on the
      -- buildable spot find_non_colliding_position finds from that ghost. Crater tiles take no
      -- building, as their collision mask has water_tile
      -- (true-nukes-refreshed/prototypes/nukes/data-nuke-terrain.lua), so the spot is the
      -- buildable one nearest the ghost that the search finds, off the crater's tiles; a say line
      -- gives both roboports' distances to it.
      -- The run fails if either covers one of that kind's two tiles. While crater tiles refuse
      -- buildings neither can, as both tiles are still crater tiles here; the check guards
      -- against the collision masks changing.
      for i, t in pairs(ghosts) do
        if t.name == "nuclear-crater-shallow-fill" then
          local gx, gy = t.position.x, t.position.y
          local near_at = s.find_non_colliding_position("roboport", {gx, gy}, 40, 1)
          local near = s.create_entity{name = "roboport", position = near_at, force = "player"}
          near.energy = 100000000
          near.insert{name = "construction-robot", count = 10}
          local near_chest = s.create_entity{name = "storage-chest", force = "player",
            position = s.find_non_colliding_position("storage-chest", near_at, 10, 1)}
          near_chest.insert{name = "landfill", count = 10}
          -- ghosts[i] and cursor[i] are the same kind's two tiles.
          for _, kind_tile in pairs({t, cursor[i]}) do
            local x, y = kind_tile.position.x + 0.5, kind_tile.position.y + 0.5
            for _, e in pairs({near, near_chest}) do
              local box = e.bounding_box
              if x > box.left_top.x and x < box.right_bottom.x and y > box.left_top.y
                and y < box.right_bottom.y then
                storage.landfill_port_covers = true
              end
            end
          end
          say("second roboport at", near_at.x, near_at.y, "distance to the ghost",
            string.format("%.1f", math.sqrt((near_at.x - gx - 0.5) ^ 2 + (near_at.y - gy - 0.5) ^ 2)),
            "first roboport's", string.format("%.1f",
              math.sqrt((port_at.x - gx - 0.5) ^ 2 + (port_at.y - gy - 0.5) ^ 2)),
            "storage chest", near_chest.valid, "covers a tile of the kind",
            storage.landfill_port_covers == true)
        end
      end
      storage.landfill_cursor, storage.landfill_ghosts = cursor, ghosts
      storage.robot_tiles = {}
      for _, t in pairs(ghosts) do
        local g = s.create_entity{name = "tile-ghost", inner_name = "landfill", force = "player",
          position = {t.position.x + 0.5, t.position.y + 0.5}}
        say("ghost on crater", t.name, g and "created" or "NOT CREATED")
      end
      if not (p.character and p.character.valid) then
        storage.landfill_dead = true
        say("character", "dead")
        return
      end
      p.cursor_stack.set_stack{name = "landfill", count = 100}
      -- The character crosses to the crater for each build and comes back to the lab surface, as
      -- one left beside a fresh crater can die there.
      for _, t in pairs(cursor) do
        local pos = {x = t.position.x + 0.5, y = t.position.y + 0.5}
        p.teleport(s.find_non_colliding_position("character", pos, 10, 0.5) or pos, s)
        t.can_build = p.can_build_from_cursor{position = pos, terrain_building_size = 1}
        p.build_from_cursor{position = pos, terrain_building_size = 1}
        t.right_after = s.get_tile(t.position).name
        say("cursor landfill on crater", t.name, "can build", t.can_build, "tile now", t.right_after)
        p.teleport({0, 0}, lab)
      end
    end},
    {2400, function()
      local s = surface()
      local landfilled, has_deep = 0, false
      for _, t in pairs(storage.landfill_cursor) do
        if t.name == "nuclear-deep" then has_deep = true end
        local now = s.get_tile(t.position).name
        say("crater tile from the cursor", t.name, "now", now)
        if t.can_build and t.right_after == "landfill" and now == "landfill" then landfilled = landfilled + 1 end
      end
      -- The crater goes on filling with water, so a ghost's tile can turn to water before a robot
      -- reaches it, and landfill on water proves nothing: the robot's build must have replaced a
      -- crater tile.
      local crater_kind = {}
      for _, name in pairs(fillable) do crater_kind[name] = true end
      for _, t in pairs(storage.landfill_ghosts) do
        local now = s.get_tile(t.position).name
        local replaced = storage.robot_tiles[t.position.x .. "," .. t.position.y]
        say("crater tile from a ghost", t.name, "now", now, "robot built over", replaced)
        if now == "landfill" and crater_kind[replaced] then landfilled = landfilled + 1 end
      end
      local kinds = #storage.landfill_cursor
      say("nuclear-deep among the kinds", has_deep)
      finish(storage.landfill_row and not storage.landfill_dead and has_deep and landfilled == 2 * kinds
        and not storage.landfill_port_covers,
        "the row was as expected, and on a real 20 t crater, of each of the " .. kinds
        .. " crater kinds it left, nuclear-deep among them, a tile took landfill from the cursor and"
        .. " another had its ghost's landfill built by robots over a crater tile of any kind")
    end},
  }
end

-- getGlobal and setGlobal (true-nukes-refreshed/control.lua) through the remote interface. True
-- Nukes keeps allowAchievements in its storage from control.lua on, so getGlobal must show it. Then a marker is added to that table and
-- handed back with setGlobal: a later getGlobal must show the marker with allowAchievements kept,
-- and a blast after it must run on the replaced table without a script error. remote.call copies
-- tables, so this sees the contents of storage, not the table itself.
probes.globals = function()
  return {
    {1, function()
      player_with_character()
      local got = remote.call("True-Nukes Scripts", "getGlobal")
      say("getGlobal", type(got), type(got) == "table" and tostring(got.allowAchievements) or "")
      storage.got_contents = type(got) == "table" and got.allowAchievements == true
      if type(got) ~= "table" then return end
      got.tn_probe_marker = 23
      remote.call("True-Nukes Scripts", "setGlobal", got)
      local again = remote.call("True-Nukes Scripts", "getGlobal")
      say("after setGlobal", type(again), type(again) == "table" and tostring(again.tn_probe_marker) or "",
        type(again) == "table" and tostring(again.allowAchievements) or "")
      storage.set_kept = type(again) == "table" and again.tn_probe_marker == 23 and again.allowAchievements == true
      detonate("-atomic-20t", {x = 0, y = 0})
    end},
    {600, function()
      local again = remote.call("True-Nukes Scripts", "getGlobal")
      local marker = type(again) == "table" and again.tn_probe_marker
      say("after blast", "marker", tostring(marker), "effects", effects_named("Atomic Weapon hit 20t"), "crater", crater_tiles())
      finish(storage.got_contents and storage.set_kept and marker == 23 and effects_named("Atomic Weapon hit 20t") > 0,
        "getGlobal showed the contents of storage, allowAchievements included, and the contents setGlobal handed back were kept with a blast running")
    end},
  }
end

-- setGlobal over a save and reload. game.reload_mods acts, for every mod, like saving and loading:
-- storage is serialised, each mod's Lua state is rebuilt from control.lua, and on_load runs. A test
-- run cannot save to disk: game.auto_save wrote no file under --test-scenario on 2.1.24.
-- The first pass hands True Nukes a copy of its storage with a marker added, through setGlobal, and
-- reloads. This mod's state is rebuilt too, so the probe starts again, and storage.reloaded says
-- which pass it is. The second pass reads True Nukes' storage back through getGlobal: the marker
-- must be there with allowAchievements kept, and a blast must run on it without a script error.
-- remote.call copies tables, so this sees the contents of the reloaded storage, not the table.
local SAVED_GLOBALS_MARKER = 2323

probes.savedglobals = function()
  if not storage.reloaded then
    return {
      {1, function()
        player_with_character()
        local contents = remote.call("True-Nukes Scripts", "getGlobal")
        if type(contents) ~= "table" then return finish(false, "getGlobal returned " .. type(contents)) end
        contents.tn_probe_saved_marker = SAVED_GLOBALS_MARKER
        remote.call("True-Nukes Scripts", "setGlobal", contents)
        local again = remote.call("True-Nukes Scripts", "getGlobal")
        say("before reload", "marker", tostring(again.tn_probe_saved_marker), "allowAchievements", tostring(again.allowAchievements))
        storage.reloaded = true
        game.reload_mods()
      end},
    }
  end
  return {
    {1, function()
      local contents = remote.call("True-Nukes Scripts", "getGlobal")
      local marker = type(contents) == "table" and contents.tn_probe_saved_marker
      local allow = type(contents) == "table" and contents.allowAchievements
      say("after reload", "tick", game.tick, "marker", tostring(marker), "allowAchievements", tostring(allow))
      storage.reload_kept = marker == SAVED_GLOBALS_MARKER and allow == true
      detonate("-atomic-20t", {x = 0, y = 0})
    end},
    {600, function()
      local contents = remote.call("True-Nukes Scripts", "getGlobal")
      local marker = type(contents) == "table" and contents.tn_probe_saved_marker
      say("after blast", "marker", tostring(marker), "effects", effects_named("Atomic Weapon hit 20t"))
      finish(storage.reload_kept and marker == SAVED_GLOBALS_MARKER and effects_named("Atomic Weapon hit 20t") > 0,
        "the contents setGlobal handed True Nukes, marker and allowAchievements, survived game.reload_mods, and a blast ran on them")
    end},
  }
end

-- A short run for settings variants: count what was generated, set off two small warheads if they
-- exist, and research automation by script, which runs the nuclear tests' on_research_finished
-- handler (#115). It passes if the game loads and runs 600 ticks without a script error.
probes.basic = function()
  return {
    {1, function()
      local counts = {}
      for _, t in pairs({"ammo", "capsule", "item"}) do
        local n = 0
        for name, proto in pairs(prototypes.item) do
          if proto.type == t and (string.match(name, "atomic") or string.match(name, "thermobaric") or string.match(name, "TN%-")) then n = n + 1 end
        end
        counts[#counts + 1] = t .. "=" .. n
      end
      say("generated", table.concat(counts, " "))
      player_with_character()
      game.forces.player.technologies["automation"].researched = true
      if prototypes.entity["warhead-util-projectile-atomic-2t"] then detonate("-atomic-2t", {x = 200, y = 0}) end
      if prototypes.entity["warhead-util-projectile-thermobaric-1"] then detonate("-thermobaric-1", {x = -200, y = 0}) end
    end},
    {600, function()
      say("effects", #storage.effects, "crater", crater_tiles())
      finish(true, "ran without a script error")
    end},
  }
end

-- Achievements, in a real windowed game, because headless runs never report them. port-probe.ps1
-- creates a new save, so no /c ever ran, loads it with --load-game and stops the game once PROBE
-- RESULT is printed: script.finish_test does nothing outside a test run. The probe's own unlock of
-- nuke-self shows that achievement events arrive at all, and detonate-1Gt, unlocked from
-- on_pre_player_died below, that they arrive from a death. The test site is 600 tiles away so the
-- 20 t blast cannot kill the character first.
local wanted_achievements = {"nuke-self", "shoot-fusion", "test-20t", "detonate-1Gt", "lose-nuke"}

probes.achieve = function()
  local site
  return {
    {1, function()
      local p = player_with_character()
      say("cheat_mode", p.cheat_mode, "controller", p.controller_type)
      p.unlock_achievement("nuke-self")
      generate({x = 0, y = -60}, 2)
      local fusion = surface().create_entity{name = "fusion-test-site", position = {0, -60}, force = "player"}
      say("fusion-test-site", fusion and fusion.valid, "damage", fusion and fusion.damage(10, "player", "physical"))
      research_prerequisites("atomic-bomb")
      generate({x = 0, y = -600}, 3)
      site = surface().create_entity{name = "nuclear-test-site", position = {0, -600}, force = "player", raise_built = true}
      say("nuclear-test-site", site and site.valid, "inserted", site.insert{name = "TN-warhead-20--1", count = 1})
    end},
    {1900, function()
      local p = player_with_character()
      say("inserted in player", p.insert{name = "TN-warhead-20--1", count = 1})
      say("killing character", p.character and p.character.valid)
      p.character.die()
    end},
    {2100, function()
      local missing = {}
      for _, name in pairs(wanted_achievements) do
        if not storage.achievements[name] then missing[#missing + 1] = name end
      end
      say("effects 20t", effects_named("Atomic Weapon hit 20t"), "missing", table.concat(missing, ","))
      finish(#missing == 0, "every wanted achievement was gained: " .. table.concat(wanted_achievements, ","))
    end},
  }
end

-- lose-nuke must stay locked once cheat mode has turned True Nukes' achievements off (#34). Run
-- windowed and on its own save, because turning achievements off lasts for the save: achieve
-- shows the same death unlocks lose-nuke when they are allowed. detonate-1Gt, unlocked from
-- on_pre_player_died below, is the control that unlocks made at this death still arrive.
probes.achievecheat = function()
  return {
    {1, function()
      local p = player_with_character()
      p.cheat_mode = true
      say("cheat_mode", p.cheat_mode, "inserted in player", p.insert{name = "TN-warhead-20--1", count = 1})
    end},
    {60, function()
      local p = player_with_character()
      say("killing character", p.character and p.character.valid)
      p.character.die()
    end},
    {260, function()
      local control, lost = storage.achievements["detonate-1Gt"], storage.achievements["lose-nuke"]
      say("detonate-1Gt", control, "lose-nuke", lost)
      finish(control and not lost, "with cheat mode on, the death unlocked detonate-1Gt and not lose-nuke")
    end},
  }
end

-- multi-force-500t (#116), windowed like achieve: the one player is on force player, A, and a force
-- B, made here, has none. Each named force tests a TN-warhead-500--1 at a test site of its own, in
-- turn, the second at tick 2400, where a pass needs the first counted and the achievement still
-- locked; each site is on a lab-tile surface of its own, so no blast reaches the character or the
-- other site. multiforcea: B tests, then A, and the player
-- must gain the achievement (the detonating force's branch of building_detonated in
-- true-nukes-refreshed/scripts/achievement-system.lua). multiforceb: A, then B (the other force's
-- branch). multiforcec: A alone, and it must not unlock. The probe's own unlock of nuke-self, as
-- in achieve, shows that achievement events arrive, and a pass needs cheat mode off at the start
-- and the end, as #116 asks, and True Nukes' achievements still allowed at the end: the probe's
-- own unlock does not go through checkAllowAchievements, so only that says the mod could award.
local function multiforce_probe(order)
  local forces, sites, first_ok, cheat_at_start = {}, 0, false, nil
  local function test_500t(force)
    sites = sites + 1
    local lab = game.create_surface("tn-multiforce-" .. sites)
    lab.generate_with_lab_tiles = true
    generate({x = 0, y = 0}, 3, lab)
    local site = lab.create_entity{name = "nuclear-test-site", position = {0, 0}, force = force, raise_built = true}
    say("multiforce", force.name, "tests on", lab.name, "inserted", site.insert{name = "TN-warhead-500--1", count = 1})
  end
  local function counted(force)
    local tests = (remote.call("True-Nukes Scripts", "getGlobal").nuclearTests or {})[force.index] or {}
    return tests["test-pack-atomic-500t-1"] or 0
  end
  local steps = {
    {1, function()
      local p = player_with_character()
      forces.A = game.forces.player
      forces.B = game.create_force("tn-probe-b")
      cheat_at_start = p.cheat_mode
      say("cheat_mode", p.cheat_mode, "player force", p.force.name, "B players", #forces.B.players)
      p.unlock_achievement("nuke-self")
      test_500t(forces[order[1]])
    end},
    {2400, function()
      local early = (storage.achievements or {})["multi-force-500t"]
      first_ok = counted(forces[order[1]]) == 1 and not early
      say("multiforce", order[1], "counted", counted(forces[order[1]]), "multi-force-500t", tostring(early))
      if order[2] then test_500t(forces[order[2]]) end
    end},
    {4800, function()
      for _, name in pairs(order) do say("multiforce", name, "counted", counted(forces[name])) end
      local gained, control = storage.achievements["multi-force-500t"], storage.achievements["nuke-self"]
      local allowed = remote.call("True-Nukes Scripts", "getGlobal").allowAchievements == true
      say("multi-force-500t", tostring(gained), "nuke-self", tostring(control),
        "cheat_mode", tostring(game.players[1].cheat_mode), "allowAchievements", tostring(allowed))
      local all_counted = true
      for _, name in pairs(order) do
        if counted(forces[name]) ~= 1 then all_counted = false end
      end
      local want = order[2] ~= nil
      local no_cheat = cheat_at_start == false and not game.players[1].cheat_mode
      finish(first_ok and control and all_counted and no_cheat and allowed and (gained == true) == want,
        "after " .. table.concat(order, " then ") .. " tested, multi-force-500t " .. (want and "unlocked" or "stayed locked"))
    end},
  }
  return steps
end

probes.multiforcea = function() return multiforce_probe({"B", "A"}) end
probes.multiforceb = function() return multiforce_probe({"A", "B"}) end
probes.multiforcec = function() return multiforce_probe({"A"}) end

-- nukedEverything (true-nukes-refreshed/scripts/achievement-system.lua) from an optimised blast
-- (#35), windowed like achieve. A 100 kt blast, which optimise-100kt (default on) sends through
-- atomic_weapon_hit_optimised, lands among 1024 assemblers of the player force, credited to a chest
-- of that force, and destroy-everything must unlock. It needs 1000 buildings counted before the
-- blast and fewer than 20 left after it. The blast is 20000 tiles from spawn, beyond its reach.
local EVERYTHING_AT = {x = 0, y = 20000}
local EVERYTHING_SIDE = 32

probes.everything = function()
  return {
    {1, function()
      say("optimise-100kt", settings.global["optimise-100kt"].value, "cheat_mode", game.players[1].cheat_mode)
      local half = EVERYTHING_SIDE * 3 / 2 + 8
      local area = {{EVERYTHING_AT.x - half, EVERYTHING_AT.y - half}, {EVERYTHING_AT.x + half, EVERYTHING_AT.y + half}}
      generate(EVERYTHING_AT, 4)
      local tiles = {}
      for x = area[1][1], area[2][1] - 1 do
        for y = area[1][2], area[2][2] - 1 do tiles[#tiles + 1] = {name = "lab-dark-1", position = {x, y}} end
      end
      surface().set_tiles(tiles)
      for _, e in pairs(surface().find_entities(area)) do
        if e.valid and e.type ~= "character" then e.destroy() end
      end
      local placed = 0
      for i = 0, EVERYTHING_SIDE - 1 do
        for j = 0, EVERYTHING_SIDE - 1 do
          local pos = {EVERYTHING_AT.x + (i - EVERYTHING_SIDE / 2) * 3 + 1.5, EVERYTHING_AT.y + (j - EVERYTHING_SIDE / 2) * 3 + 1.5}
          if surface().create_entity{name = "assembling-machine-1", position = pos, force = "player"} then placed = placed + 1 end
        end
      end
      local source = surface().create_entity{name = "wooden-chest", position = {EVERYTHING_AT.x, EVERYTHING_AT.y - half + 2},
        force = "player"}
      say("assemblers placed", placed, "player force buildings",
        surface().count_entities_filtered{force = "player", type = {"furnace", "assembling-machine"}})
      detonate("-atomic-2-stage-100kt", EVERYTHING_AT, source)
    end},
    {600, function()
      local left = surface().count_entities_filtered{force = "player", type = {"furnace", "assembling-machine"}}
      local got = storage.achievements["destroy-everything"] == true
      say("effects 100kt", effects_named("Atomic Weapon hit 100kt"), "buildings left", left, "destroy-everything", got)
      finish(got, "destroy-everything unlocked from an optimised 100 kt blast over 1024 assemblers")
    end},
  }
end

-- Productivity on the nine recipes 1.1 let it reach (#114). For each, a machine that can make it
-- (the first of an assembler, a centrifuge and a chemical plant whose set_recipe takes it) is set
-- to it, and a productivity-module-3 inserted into its module inventory. A pass needs every recipe
-- to exist, find a machine and take the module; nothing about the output is read. A recipe of the
-- mod outside the nine, nuclear-test-site, must find a machine and refuse the module, so a change
-- that gives every recipe productivity fails. All recipes are enabled first, so set_recipe is not
-- refused for one still locked. It needs the default startup settings: with small-boom-material at
-- same-as-boom the two californium recipes do not exist, and it fails on them with NO RECIPE.
local PRODUCTIVITY_RECIPES = {"californium-processing", "advanced-californium-processing",
  "tritium-breeder-fuel-cell", "advanced-tritium-breeder-fuel-cell", "tritium-extraction",
  "advanced-tritium-extraction", "advanced-kovarex-enrichment-process", "FOGBANK", "neutron-reflector"}
local NO_PRODUCTIVITY_RECIPES = {"nuclear-test-site"}

probes.productivity = function()
  return {
    {1, function()
      local force = game.forces.player
      force.enable_all_recipes()
      generate({x = 0, y = 0}, 2)
      local ok = true
      local cases = {}
      for _, name in pairs(PRODUCTIVITY_RECIPES) do cases[#cases + 1] = {name, 1} end
      for _, name in pairs(NO_PRODUCTIVITY_RECIPES) do cases[#cases + 1] = {name, 0} end
      for i, case in pairs(cases) do
        local name, want = case[1], case[2]
        local verdict
        if not prototypes.recipe[name] then
          verdict = "NO RECIPE"
        else
          local machine
          for _, kind in pairs({"assembling-machine-3", "centrifuge", "chemical-plant"}) do
            local e = surface().create_entity{name = kind, position = {i * 8, 20}, force = force}
            -- The machine counts only when it now holds the recipe asked for.
            local recipe = e and pcall(e.set_recipe, name) and e.get_recipe()
            if recipe and recipe.name == name then machine = e break end
            if e then e.destroy() end
          end
          if not machine then
            verdict = "NO MACHINE"
          else
            local inserted = machine.get_module_inventory().insert{name = "productivity-module-3", count = 1}
            verdict = machine.name .. " took " .. inserted
            if inserted ~= want then verdict = verdict .. ", not " .. want end
          end
        end
        say("productivity", name, verdict)
        if not string.find(verdict, " took " .. want .. "$") then ok = false end
      end
      finish(ok, "a productivity module went into the machine making each of the nine recipes, and not"
        .. " into the one making nuclear-test-site")
    end},
  }
end

-- What the centrifuge recipes that return uranium or reflectors do with modules (#192, #209), each
-- case over CRAFTS crafts of normal ingredients in the probe mod's fast centrifuge, which is given
-- exactly those and must use them up. The run prints the tick each case was last seen to give
-- something, so that how much time is left shows. A pass needs:
--
-- - with two normal productivity module 3s, 10 % each, advanced californium and advanced tritium
--   extraction to give 1.2 times what RETURNS says of each item, and advanced californium less
--   uranium-235 and fewer reflectors than it takes;
-- - with Quality on, the same with two legendary ones, 25 % each; a real centrifuge to take a
--   quality module for californium processing and none for advanced kovarex; and with two legendary
--   quality module 3s, all four recipes in RETURNS to give some of their product above normal
--   quality, and every other item at normal only.
local CRAFTS, FAST_CENTRIFUGES = 1000, 10
local RETURNS = {
  ["californium-processing"] = {product = "californium", a_craft = {["uranium-235"] = 9, californium = 1}},
  ["advanced-californium-processing"] = {product = "californium",
    a_craft = {["uranium-235"] = 4, ["uranium-238"] = 1, ["neutron-reflector"] = 1.6, californium = 1}},
  ["tritium-extraction"] = {product = "tritium-canister", a_craft = {["uranium-238"] = 3, ["tritium-canister"] = 1}},
  ["advanced-tritium-extraction"] = {product = "tritium-canister",
    a_craft = {["uranium-238"] = 2, ["neutron-reflector"] = 0.8, ["tritium-canister"] = 1}},
}
probes.centrifugequality = function()
  local quality_on = script.active_mods["quality"] ~= nil
  local cases = {}
  local function add(recipe, module, quality)
    cases[#cases + 1] = {recipe = recipe, module = module, quality = quality}
  end
  for _, recipe in pairs({"advanced-californium-processing", "advanced-tritium-extraction"}) do
    add(recipe, "productivity-module-3", "normal")
    if quality_on then add(recipe, "productivity-module-3", "legendary") end
  end
  if quality_on then
    for recipe, _ in pairs(RETURNS) do add(recipe, "quality-module-3", "legendary") end
  end
  local LAST = 9000

  -- Fill each machine's inputs from what is left of its share, and empty its output.
  local function tend()
    for _, case in pairs(cases) do
      for _, m in pairs(case.machines) do
        for name, left in pairs(m.left) do
          if left > 0 then m.left[name] = left - m.entity.insert{name = name, count = left} end
        end
        local output = m.entity.get_output_inventory()
        for _, stack in pairs(output.get_contents()) do
          case.made[stack.name] = case.made[stack.name] or {normal = 0, better = 0}
          local grade = stack.quality == "normal" and "normal" or "better"
          case.done = game.tick
          case.made[stack.name][grade] = case.made[stack.name][grade] + stack.count
        end
        output.clear()
      end
    end
  end

  local steps = {
    {1, function()
      game.forces.player.enable_all_recipes()
      -- A craft gives only qualities its force has unlocked.
      for name, _ in pairs(prototypes.quality) do game.forces.player.unlock_quality(name) end
      generate({x = 0, y = 0}, 4)
      for i, case in pairs(cases) do
        case.made, case.machines, case.taken, case.modules = {}, {}, {}, 0
        for k = 1, FAST_CENTRIFUGES do
          local entity = surface().create_entity{name = "tn-probe-fast-centrifuge", position = {k * 4, i * 4}, force = "player"}
          entity.set_recipe(case.recipe)
          case.modules = case.modules + entity.get_module_inventory().insert{name = case.module, count = 2, quality = case.quality}
          local left = {}
          for _, ingredient in pairs(prototypes.recipe[case.recipe].ingredients) do
            left[ingredient.name] = ingredient.amount * CRAFTS / FAST_CENTRIFUGES
            case.taken[ingredient.name] = ingredient.amount
          end
          case.machines[k] = {entity = entity, left = left}
        end
      end
    end},
  }
  for tick = 2, LAST - 1, 20 do steps[#steps + 1] = {tick, tend} end
  steps[#steps + 1] = {LAST, function()
    tend()
    local check, passed = checker("centrifugequality")
    for _, case in pairs(cases) do
      local name = case.recipe .. " with two " .. case.quality .. " " .. case.module .. "s"
      local idle = true
      for _, m in pairs(case.machines) do
        if m.entity.is_crafting() or not m.entity.get_inventory(defines.inventory.crafter_input).is_empty() then idle = false end
        for _, left in pairs(m.left) do if left > 0 then idle = false end end
      end
      check(idle and case.modules == 2 * FAST_CENTRIFUGES, name, "took", case.modules, "and used up", CRAFTS,
        "crafts of ingredients, the last seen at tick", case.done, "of", game.tick)
      for item, amount in pairs(RETURNS[case.recipe].a_craft) do
        local made = case.made[item] or {normal = 0, better = 0}
        local per_craft = (made.normal + made.better) / CRAFTS
        local shown = string.format("%s, %.2f a craft of %s taken, %d above normal", item, per_craft, tostring(case.taken[item] or 0), made.better)
        if case.module == "productivity-module-3" then
          check(math.abs(per_craft - 1.2 * amount) <= 0.1 and (not case.taken[item] or per_craft < case.taken[item]),
            name, shown, "want", 1.2 * amount)
        else
          check(math.abs(per_craft - amount) <= 0.1 and (made.better > 0) == (item == RETURNS[case.recipe].product), name, shown, "want", amount)
        end
      end
    end
    if quality_on then
      for recipe, want in pairs({["californium-processing"] = 1, ["advanced-kovarex-enrichment-process"] = 0}) do
        local entity = surface().create_entity{name = "centrifuge", position = {-20, 0}, force = "player"}
        entity.set_recipe(recipe)
        local took = entity.get_module_inventory().insert{name = "quality-module-3", count = 1}
        check(entity.get_recipe().name == recipe and took == want, "a centrifuge on", recipe, "took", took, "quality modules, want", want)
        entity.destroy()
      end
    end
    finish(passed(), quality_on and "quality reaches only the californium and the tritium, advanced kovarex takes no quality module, and advanced californium and advanced tritium stop at 20 % productivity"
      or "two normal productivity module 3s give advanced californium and advanced tritium 20 %; Quality is off, so nothing else was tried")
  end}
  return steps
end

-- How long a test site of each quality counts down (#193): the ticks from putting the same warhead
-- in to its blast. A pass needs, for both sites, every quality to take as long as normal, among
-- them the one the probe mod adds in its data-updates.lua, and every other site to have more health
-- than a normal one.
local COUNTDOWN_SITES = {
  {site = "nuclear-test-site", warhead = "TN-warhead-20--1", effect = "Atomic Weapon hit 20t"},
  {site = "fusion-test-site", warhead = "TN-warhead-big--1", recipe = "detonation-atomic-2-stage-15kt-1",
    effect = "Atomic Weapon hit 15kt"},
}
probes.sitecountdown = function()
  local runs, start_tick = {}, nil
  return {
    {1, function()
      if not script.active_mods["quality"] then
        finish(false, "this probe needs the quality mod: run port-probe.ps1 with -With quality")
        return
      end
      player_with_character()
      local qualities = {}
      for name, _ in pairs(prototypes.quality) do
        -- quality-unknown is the game's stand-in for one a removed mod had.
        if name ~= "quality-unknown" then qualities[#qualities + 1] = name end
      end
      say("sitecountdown qualities", table.concat(qualities, " "))
      for _, case in pairs(COUNTDOWN_SITES) do
        for _, quality in pairs(qualities) do
          local lab = game.create_surface("tn-countdown-" .. case.site .. "-" .. quality)
          lab.generate_with_lab_tiles = true
          generate({x = 0, y = 0}, 3, lab)
          local building = lab.create_entity{name = case.site, position = {x = 0, y = 0}, force = "player",
            quality = quality, raise_built = true}
          if case.recipe then building.set_recipe(case.recipe) end
          building.insert{name = case.warhead, count = 1}
          runs[#runs + 1] = {case = case, quality = quality, surface = lab.index, health = building.max_health}
        end
      end
      start_tick = game.tick
    end},
    {4500, function()
      local check, passed = checker("sitecountdown")
      check(prototypes.quality["tn-probe-quality"] ~= nil, "the quality the probe mod adds is there")
      local normal = {}
      for _, run in pairs(runs) do
        for _, e in pairs(storage.effects) do
          if e.surface == run.surface and e.id == run.case.effect then run.ticks = run.ticks or e.tick - start_tick end
        end
        if run.quality == "normal" then normal[run.case.site] = run end
      end
      for _, run in pairs(runs) do
        local base = normal[run.case.site]
        check(run.ticks ~= nil and run.ticks == base.ticks and (run == base or run.health > base.health),
          run.case.site, run.quality, "ticks", run.ticks, "health", run.health)
      end
      finish(#runs > 0 and passed(), "each site counts down as long at every quality, and a better one has more health")
    end},
  }
end

-- What a recycler does with the test sites (#193). A pass needs a real recycler to take each site;
-- the probe mod's fast ones to return, over SITES_RECYCLED of each, a quarter of every ingredient
-- on average and nothing else; and no recycling recipe for a detonation-* item.
local SITES_RECYCLED, FAST_RECYCLERS = 1000, 10
probes.siterecycle = function()
  local sites = {{name = "nuclear-test-site"}, {name = "fusion-test-site"}}
  local check, passed = checker("siterecycle")
  local LAST = 2500
  local function tend()
    for _, site in pairs(sites) do
      for _, m in pairs(site.machines) do
        if m.left > 0 then m.left = m.left - m.entity.insert{name = site.name, count = 1} end
        local output = m.entity.get_output_inventory()
        for _, stack in pairs(output.get_contents()) do site.made[stack.name] = (site.made[stack.name] or 0) + stack.count end
        output.clear()
      end
    end
  end
  local steps = {
    {1, function()
      if not script.active_mods["recycler"] then
        finish(false, "this probe needs the recycler mod: run port-probe.ps1 with -With quality")
        return
      end
      -- The recycler's own technology unlocks every recycling recipe.
      game.forces.player.technologies.recycling.researched = true
      generate({x = 0, y = 0}, 3)
      for i, site in pairs(sites) do
        local real = surface().create_entity{name = "recycler", position = {-20, i * 8}, force = "player"}
        local took = real.insert{name = site.name, count = 1}
        check(took == 1, "a recycler took", took, site.name)
        site.machines, site.made = {}, {}
        for k = 1, FAST_RECYCLERS do
          site.machines[k] = {left = SITES_RECYCLED / FAST_RECYCLERS,
            entity = surface().create_entity{name = "tn-probe-fast-recycler", position = {k * 4, i * 8}, force = "player"}}
        end
      end
      local detonations, recycled = 0, {}
      for name, _ in pairs(prototypes.item) do
        if string.match(name, "^detonation%-") then
          detonations = detonations + 1
          if prototypes.recipe[name .. "-recycling"] then recycled[#recycled + 1] = name end
        end
      end
      check(detonations > 0 and #recycled == 0, detonations, "detonation items, with a recycling recipe:", #recycled, table.concat(recycled, " "))
    end},
  }
  for tick = 2, LAST - 1, 4 do steps[#steps + 1] = {tick, tend} end
  steps[#steps + 1] = {LAST, function()
    tend()
    for _, site in pairs(sites) do
      local busy = 0
      for _, m in pairs(site.machines) do
        if m.left > 0 or m.entity.is_crafting() or not m.entity.get_inventory(defines.inventory.crafter_input).is_empty() then
          busy = busy + 1
        end
      end
      check(busy == 0, SITES_RECYCLED, site.name, "recycled, recyclers with some left", busy)
      for _, ingredient in pairs(prototypes.recipe[site.name].ingredients) do
        local got, want = (site.made[ingredient.name] or 0) / SITES_RECYCLED, ingredient.amount / 4
        check(math.abs(got - want) <= 0.1, site.name, ingredient.name, string.format("%.2f", got), "a site, want", want)
        site.made[ingredient.name] = nil
      end
      check(next(site.made) == nil, site.name, "gave anything else:", next(site.made) or "no")
    end
    finish(passed(), "a recycler takes both sites and returns a quarter of each ingredient, and no detonation item recycles")
  end}
  return steps
end

-- How the crater tiles' edges look (#113), windowed because a headless run draws nothing. Stills go
-- to script-output/crateredges/, which port-probe.ps1 -OutputDir keeps; in the panel and the rings
-- each tile is named by a text drawn beside it. Three scenes, each on grass-1 far from the
-- character:
-- - panel: each of nuclear-shallow, nuclear-crater, nuclear-deep and nuclear-high as an 8 by 8
--   square on grass, and again as a square whose lower edge meets a strip of water;
-- - rings: the tiles as a crater lays them, from the centre out nuclear-deep-fill,
--   nuclear-deep-shallow-fill, nuclear-deep, nuclear-crater with a patch of
--   nuclear-crater-shallow-fill, nuclear-shallow, nuclear-high and nuclear-ground;
-- - blast: a real 20 t blast at the edge of a pond, with deepwater at its centre for nuclear-deep,
--   as the landfill probe lays it (#124): 3540 ticks on as it is, and at 3600 with every entity
--   but the character and every decorative removed, since its radiation clouds, smoke entities,
--   hid the tiles.
-- A pass needs each tile it reads back as set (a tile of each panel square, the water row under the
-- by-water squares, each ring and the patch), when set and again when the stills are taken; every
-- crater kind in the blast's crater but the fills, which water may or may not reach; and every
-- screenshot call to return; it does not judge how the stills look, which is for a person. The
-- result is printed 120 ticks after the last still, so -OutputDir's copy finds the files written.
local EDGES = {panel = {x = 0, y = -1200}, rings = {x = 0, y = -1300}, blast = {x = 0, y = -1450}}
local EDGE_TILES = {"nuclear-shallow", "nuclear-crater", "nuclear-deep", "nuclear-high"}

local function label(text, position)
  rendering.draw_text{text = text, surface = surface(), target = position, color = {1, 1, 1},
    scale = 1.5, alignment = "center", vertical_alignment = "middle"}
end

local function clear_area(centre, half)
  generate(centre, 3)
  local area = {{centre.x - half, centre.y - half}, {centre.x + half, centre.y + half}}
  for _, e in pairs(surface().find_entities(area)) do
    if e.valid and e.type ~= "character" then e.destroy() end
  end
  local tiles = {}
  for x = centre.x - half, centre.x + half - 1 do
    for y = centre.y - half, centre.y + half - 1 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end
  end
  surface().set_tiles(tiles)
end

local function square(name, x0, y0, side)
  local tiles = {}
  for x = x0, x0 + side - 1 do
    for y = y0, y0 + side - 1 do tiles[#tiles + 1] = {name = name, position = {x, y}} end
  end
  surface().set_tiles(tiles)
end

local function ring_tile(dx, dy)
  local d = math.sqrt(dx * dx + dy * dy)
  if d < 2 then return "nuclear-deep-fill" end
  if d < 4 then return "nuclear-deep-shallow-fill" end
  if d < 8 then return "nuclear-deep" end
  if d < 13 then
    if dx > 6 and math.abs(dy) < 4 then return "nuclear-crater-shallow-fill" end
    return "nuclear-crater"
  end
  if d < 18 then return "nuclear-shallow" end
  if d < 22 then return "nuclear-high" end
  if d < 26 then return "nuclear-ground" end
  return nil
end

local function shot(name, position, zoom, resolution)
  local ok, err = pcall(game.take_screenshot, {surface = surface(), position = position, zoom = zoom,
    resolution = resolution, path = "crateredges/" .. name .. ".png", show_gui = false,
    show_entity_info = false, daytime = 0, hide_clouds = true})
  say("screenshot", name, ok and "asked" or ("FAILED " .. tostring(err)))
  return ok
end

probes.crateredges = function()
  local shots_ok, tiles_ok = true, true
  -- Each tile the probe reads back: what it is, where, and the tile set there. check_placed reads
  -- them all when they are set and again in the step that takes the panel and rings stills.
  local placed = {}
  local function place(what, position, name) placed[#placed + 1] = {what, position, name} end
  local function check_placed(when, each)
    local right = 0
    for _, c in pairs(placed) do
      local at = surface().get_tile(c[2][1], c[2][2]).name
      if at == c[3] then right = right + 1 else tiles_ok = false end
      if each or at ~= c[3] then say(when, c[1], "at", c[2][1] .. "," .. c[2][2], at) end
    end
    say(when, right, "of", #placed, "tiles as set")
  end
  return {
    {1, function()
      player_with_character()
      surface().always_day = true
      local p = EDGES.panel
      clear_area(p, 32)
      square("water", p.x - 32, p.y + 6, 64)
      for i, name in pairs(EDGE_TILES) do
        local x0 = p.x - 28 + (i - 1) * 15
        square(name, x0, p.y - 18, 8)
        square(name, x0, p.y - 2, 8)
        label(name, {x0 + 4, p.y - 21})
        label(name, {x0 + 4, p.y - 5})
        place("panel " .. name .. " on grass", {x0 + 4, p.y - 14}, name)
        -- The by-water square's last row, and the water row under it.
        place("panel " .. name .. " by water", {x0 + 4, p.y + 5}, name)
        place("panel water under " .. name, {x0 + 4, p.y + 6}, "water")
      end
      local r = EDGES.rings
      clear_area(r, 32)
      local tiles = {}
      for dx = -27, 26 do
        for dy = -27, 26 do
          local name = ring_tile(dx + 0.5, dy + 0.5)
          if name then tiles[#tiles + 1] = {name = name, position = {r.x + dx, r.y + dy}} end
        end
      end
      surface().set_tiles(tiles)
      for _, l in pairs({{"nuclear-deep-fill", 0}, {"nuclear-deep-shallow-fill", -3}, {"nuclear-deep", -6},
          {"nuclear-crater", -10.5}, {"nuclear-shallow", -15.5}, {"nuclear-high", -20}, {"nuclear-ground", -24}}) do
        label(l[1], {r.x, r.y + l[2]})
        place("rings " .. l[1], {r.x, r.y + math.floor(l[2])}, l[1])
      end
      label("nuclear-crater-shallow-fill", {r.x + 10, r.y})
      place("rings nuclear-crater-shallow-fill", {r.x + 9, r.y}, "nuclear-crater-shallow-fill")
      check_placed("set", true)
      local b = EDGES.blast
      clear_area(b, 64)
      local water = {}
      for x = 3, 30 do for y = -30, 30 do water[#water + 1] = {name = "water", position = {b.x + x, b.y + y}} end end
      -- deepwater at the centre comes out as nuclear-deep, as in the landfill probe (#124).
      for x = -2, 2 do
        for y = -2, 2 do
          if x * x + y * y <= 4 then water[#water + 1] = {name = "deepwater", position = {b.x + x, b.y + y}} end
        end
      end
      surface().set_tiles(water)
      detonate("-atomic-20t", b)
    end},
    -- The blast's crater as a player first sees it, radiation clouds and all. A still shows the
    -- world as the step that asks for it leaves it (seen on 2.1.24, #140), so the clouds are
    -- removed in a later step.
    {3540, function()
      shots_ok = shot("blast", EDGES.blast, 0.5, {1920, 1920}) and shots_ok
    end},
    -- Every entity but the character, and the decoratives, removed from the crater; the count by
    -- type and name says what was removed. Then, in the same step, the crater's tiles counted and
    -- its bare stills asked for, so both show the tiles as the removal left them.
    {3600, function()
      local area = {{EDGES.blast.x - 64, EDGES.blast.y - 64}, {EDGES.blast.x + 64, EDGES.blast.y + 64}}
      local types = {}
      for _, e in pairs(surface().find_entities(area)) do
        if e.valid and e.type ~= "character" then
          types[e.type .. ":" .. e.name] = (types[e.type .. ":" .. e.name] or 0) + 1
          e.destroy()
        end
      end
      local parts = {}
      for k, n in pairs(types) do parts[#parts + 1] = k .. "=" .. n end
      table.sort(parts)
      say("blast removed", table.concat(parts, " "))
      surface().destroy_decoratives{area = area}
      area = {{EDGES.blast.x - 60, EDGES.blast.y - 60}, {EDGES.blast.x + 60, EDGES.blast.y + 60}}
      parts = {}
      for _, name in pairs(fillable) do
        parts[#parts + 1] = name .. "=" .. surface().count_tiles_filtered{area = area, name = name}
      end
      for _, name in pairs(permanent) do
        parts[#parts + 1] = name .. "=" .. surface().count_tiles_filtered{area = area, name = name}
      end
      say("blast tiles", table.concat(parts, " "))
      for _, name in pairs(EDGE_TILES) do
        if surface().count_tiles_filtered{area = area, name = name} == 0 then
          say("blast", "no", name)
          tiles_ok = false
        end
      end
      shots_ok = shot("blast-bare", EDGES.blast, 0.5, {1920, 1920}) and shots_ok
      shots_ok = shot("blast-close", EDGES.blast, 1, {1920, 1440}) and shots_ok
    end},
    {3660, function()
      check_placed("drawn", false)
      shots_ok = shot("panel", EDGES.panel, 1, {1920, 1440}) and shots_ok
      shots_ok = shot("panel-close", {EDGES.panel.x - 16, EDGES.panel.y + 2}, 2, {1920, 1080}) and shots_ok
      shots_ok = shot("rings", EDGES.rings, 1, {1920, 1920}) and shots_ok
      shots_ok = shot("rings-close", {EDGES.rings.x + 11, EDGES.rings.y}, 2, {2400, 1080}) and shots_ok
    end},
    {3780, function()
      finish(shots_ok and tiles_ok, "every tile read back as set, the four crater tiles in the 20 t crater, and every still asked for")
    end},
  }
end

script.on_init(function()
  if windowed_probe and remote.interfaces["freeplay"] then
    -- The crash-site intro takes the character away for a cutscene.
    remote.call("freeplay", "set_disable_crashsite", true)
    remote.call("freeplay", "set_skip_intro", true)
  end
end)

script.on_event(defines.events.on_player_joined_game, function(event)
  if windowed_probe and not storage.joined then
    storage.joined = event.tick
    say("joined", event.tick)
  end
end)

-- In single player the death ends the game (game.finished is true here) and the game stops ticking
-- until someone clicks Continue, so on_achievement_gained, which arrives a tick after the unlock,
-- would never come. Clearing the state here keeps the game running.
-- The inventory True Nukes' own on_pre_player_died handler sees, and a second control: an unlock
-- made in this same event, which shows that unlocks made at death arrive.
script.on_event(defines.events.on_pre_player_died, function(event)
  local p = game.players[event.player_index]
  local inv = p.get_main_inventory()
  local parts = {}
  for _, item in pairs(inv and inv.get_contents() or {}) do parts[#parts + 1] = item.name .. "x" .. item.count end
  say("pre_player_died", "main inventory", inv and #inv, table.concat(parts, ","))
  if windowed_probe then p.unlock_achievement("detonate-1Gt") end
end)

script.on_event(defines.events.on_player_died, function(event)
  say("died", "tick", event.tick, "finished", game.finished)
  if windowed_probe then game.set_game_state{game_finished = false, can_continue = true} end
end)

script.on_event(defines.events.on_achievement_gained, function(event)
  storage.achievements = storage.achievements or {}
  storage.achievements[event.achievement.name] = true
  say("achievement", event.achievement.name, "tick", event.tick)
end)

local function start()
  storage.effects = {}
  storage.worm_damage = {}
  storage.achievements = storage.achievements or {}
  local arg = windowed_probe or script.test_arg
  say("arg", arg, "tick", game.tick, "players", #game.players)
  local probe = arg and probes[arg]
  if not probe then
    finish(false, "no probe named '" .. tostring(arg) .. "'")
    return
  end
  storage.steps = {}
  for _, step in pairs(probe()) do storage.steps[#storage.steps + 1] = step end
  storage.start = game.tick
end

-- Steps are closures, which storage cannot hold across a save, so they live in a local. A probe
-- starts on the first tick of every Lua state: a run's first, and the one game.reload_mods builds
-- (savedglobals).
local steps, started

script.on_event(defines.events.on_tick, function(event)
  -- Windowed, wait 300 ticks after the player joins: unlocks on the first tick after joining had
  -- no effect when the method was tried (#16).
  if windowed_probe and not (storage.joined and event.tick >= storage.joined + 300) then return end
  if not started then started = true start() steps = storage.steps storage.steps = nil end
  if not steps then return end
  local t = event.tick - storage.start
  for _, step in pairs(steps) do
    if step[1] == t then step[2]() end
  end
end)

script.on_event(defines.events.on_script_trigger_effect, function(event)
  if not storage.effects then return end
  local pos = event.target_position or (event.target_entity and event.target_entity.valid and event.target_entity.position)
  storage.effects[#storage.effects + 1] = {id = event.effect_id, position = pos, tick = event.tick,
    quality = event.quality, surface = event.surface_index}
  if on_weapon_hit and string.match(event.effect_id, "Weapon hit") then on_weapon_hit(event.surface_index) end
  if event.effect_id ~= "Nuke firing" then say("effect", event.effect_id, pos and (pos.x .. "," .. pos.y) or "") end
end)

-- Damage to the shotgun probe's worms, summed per worm. Worms heal, so their health at the end
-- does not show it. The qualitydamage, fireshield and blastsurface
-- probes' targets go to those probes.
script.on_event(defines.events.on_entity_damaged, function(event)
  if on_target_damaged and event.entity.name ~= "small-worm-turret" then return on_target_damaged(event) end
  local unit = event.entity.unit_number
  if not (storage.worm_damage and unit and storage.worm_damage[unit]) then return end
  storage.worm_damage[unit] = storage.worm_damage[unit] + event.final_damage_amount
end, {{filter = "name", name = "small-worm-turret"}, {filter = "name", name = "tn-probe-heat-target"},
  {filter = "name", name = "tn-probe-target-car"}, {filter = "name", name = "tn-probe-grid-car"},
  {filter = "name", name = "car"}, {filter = "name", name = "tank"}})

script.on_event(defines.events.on_entity_died, function(event)
  if on_target_died then on_target_died(event) end
end)

-- The tile each robot-built tile replaced, by position, for the landfill probe.
script.on_event(defines.events.on_robot_built_tile, function(event)
  if not storage.robot_tiles then return end
  for _, t in pairs(event.tiles) do
    storage.robot_tiles[t.position.x .. "," .. t.position.y] = t.old_tile.name
  end
end)

script.on_event(defines.events.on_research_finished, function(event)
  say("researched", event.research.name)
end)
