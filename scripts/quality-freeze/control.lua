-- Quality freeze bench (#196). on_init makes the map every session loads: the ground around one
-- 15 kt blast, with its own trees and enemies, and a built-up area. A session then sets off that
-- blast at the quality quality.lua names, and logs the wall time of every tick around it and what
-- is left standing. Every line it logs starts with FREEZE. scripts/quality-freeze.ps1 runs it and
-- reads the log.

local PROJECTILE = "warhead-util-projectile-atomic-15kt"
-- The script writes quality.lua into this mod before each run; the session that makes the map has
-- none.
local has_quality, quality = pcall(require, "quality")

local FIRE = 120        -- tick of the shot, counted from the session's first tick
-- Ticks logged from the hit on. The blast wave moves about a tile a tick, so it has left all but
-- the corners of the generated ground by then.
local AFTER = 1150
-- The mod force-generates 1000 tiles around a 15 kt hit (load_r in atomic_weapon_hit,
-- true-nukes-refreshed/control.lua). Generated with the map, that stays out of the timing.
local CHUNKS = 33
-- The built-up area: a BLOCK by BLOCK block at each of these distances from the blast, in
-- DIRECTIONS directions.
local DISTANCES, DIRECTIONS, BLOCK = {250, 400, 550, 700, 850, 950}, 8, 40

local profiler, first

local function out(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
  log("FREEZE " .. table.concat(parts, " "))
end

-- One block: rows of assembling machines with their inserters and chests, a belt and a wall between
-- the rows, on concrete.
local function build(surface, x0, y0)
  local area = {{x0, y0}, {x0 + BLOCK, y0 + BLOCK}}
  for _, e in pairs(surface.find_entities(area)) do
    if e.type ~= "character" then e.destroy() end
  end
  local tiles = {}
  for x = x0, x0 + BLOCK - 1 do
    for y = y0, y0 + BLOCK - 1 do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end
  end
  surface.set_tiles(tiles)
  local function put(name, x, y)
    surface.create_entity{name = name, position = {x0 + x + 0.5, y0 + y + 0.5}, force = "player"}
  end
  for row = 0, BLOCK - 8, 8 do
    for x = 0, BLOCK - 1 do
      put("transport-belt", x, row)
      put("stone-wall", x, row + 7)
    end
    for x = 1, BLOCK - 4, 4 do
      put("assembling-machine-2", x + 1, row + 3)
      put("inserter", x + 1, row + 1)
      put("inserter", x + 1, row + 5)
      put("steel-chest", x + 1, row + 6)
      put("medium-electric-pole", x + 3, row + 3)
    end
  end
end

-- What build puts down.
local BUILT = {"transport-belt", "stone-wall", "assembling-machine-2", "inserter", "steel-chest", "medium-electric-pole"}

-- What the blast can kill, by kind, counted before and after it, outside the timed ticks. The
-- enemies are named by type and the buildings by name, as the smoke and fires a blast leaves belong
-- to forces too.
local function counts(at)
  local s = game.surfaces[1]
  out("counts", at, "trees", s.count_entities_filtered{type = "tree"},
    "enemies", s.count_entities_filtered{force = "enemy", type = {"unit", "unit-spawner", "turret"}},
    "buildings", s.count_entities_filtered{force = "player", name = BUILT})
end

script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({0, 0}, CHUNKS)
  s.force_generate_chunk_requests()
  for _, distance in pairs(DISTANCES) do
    for d = 0, DIRECTIONS - 1 do
      local angle = 2 * math.pi * d / DIRECTIONS
      build(s, math.floor(distance * math.cos(angle)) - BLOCK / 2, math.floor(distance * math.sin(angle)) - BLOCK / 2)
    end
  end
  -- The nests' own units, put there by hand: a nest that spawned more during the blast would hide
  -- what the blast kills in the counts.
  for _, nest in pairs(s.find_entities_filtered{type = "unit-spawner"}) do
    nest.disabled_by_script = true
    for _ = 1, 3 do
      local at = s.find_non_colliding_position("medium-biter", nest.position, 15, 0.5)
      if at then s.create_entity{name = "medium-biter", position = at, force = "enemy"} end
    end
  end
  counts("made")
end)

script.on_event(defines.events.on_tick, function(event)
  if not has_quality then return end
  -- Both are locals, so each session starts them anew.
  if not profiler then
    first, profiler = event.tick, helpers.create_profiler()
    out("start version", script.active_mods.base, "quality", quality, "hit", FIRE + 1, "after", AFTER)
  end
  local t = event.tick - first
  if t == FIRE - 60 then counts("before") end
  if t == FIRE then
    local e = game.surfaces[1].create_entity{name = PROJECTILE, position = {-1, 0}, target = {0, 0}, speed = 100,
      max_range = 1, force = "player", quality = quality}
    out("fired", e and "created" or "NOT CREATED")
  end
  if t == FIRE + AFTER + 10 then counts("after") end
  if t > FIRE - 30 and t <= FIRE + AFTER then log({"", "FREEZE dt ", t, " ", profiler}) end
  profiler.reset()
end)

script.on_event(defines.events.on_script_trigger_effect, function(event)
  if string.match(event.effect_id, "Weapon hit") then out("hit", event.effect_id, "quality", event.quality) end
end)
