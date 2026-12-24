-- Test-only prototypes. For the blastdamage probe (#24), two copies of the car without resistances,
-- so their blast damage can be read off directly. The flying one has no collision layers, as a
-- vehicle that flies over everything would.

local car = table.deepcopy(data.raw.car.car)
car.name = "tn-probe-car"
car.resistances = {}
car.minable = nil

local flying = table.deepcopy(car)
flying.name = "tn-probe-flying-car"
flying.collision_mask = {layers = {}}

-- A tree with a flat explosion resistance, which no base-game tree has in 2.1.24 (#38): 10 and 50%.
-- Its 1000 health lets it start damaged and survive every hit the probe gives it. No autoplace, so
-- it never generates on a map.
local tree = table.deepcopy(data.raw.tree["tree-01"])
tree.name = "tn-probe-tree"
tree.resistances = {{type = "explosion", decrease = 10, percent = 50}}
tree.max_health = 1000
tree.autoplace = nil
tree.minable = nil

-- A gun turret that takes shotgun shells, for the shotgunclear and shellslots probes (#187): base
-- has no turret that does.
local shotgun_turret = table.deepcopy(data.raw["ammo-turret"]["gun-turret"])
shotgun_turret.name = "tn-probe-shotgun-turret"
shotgun_turret.attack_parameters.ammo_category = "shotgun-shell"
shotgun_turret.minable = nil

-- Targets for the qualitydamage probe (#191), with health no blast there can take. One takes only
-- explosion damage and one only fire, so that blast and heat are read apart, and neither takes the
-- radiation clouds' poison. The car takes everything: a thermobaric's fire hits a vehicle with
-- other numbers than a building.
local function target(source, name, only)
  local e = table.deepcopy(source)
  e.name = name
  e.max_health = 1000000
  e.healing_per_tick = 0
  e.minable = nil
  e.resistances = {}
  if only then
    for damage, _ in pairs(data.raw["damage-type"]) do
      if damage ~= only then e.resistances[#e.resistances + 1] = {type = damage, percent = 100} end
    end
  end
  return e
end

-- A centrifuge a hundred times as fast that needs no power, so that the centrifugequality probe
-- (#192) gets through a thousand crafts in a short run.
local centrifuge = table.deepcopy(data.raw["assembling-machine"].centrifuge)
centrifuge.name = "tn-probe-fast-centrifuge"
centrifuge.crafting_speed = 100 * centrifuge.crafting_speed
centrifuge.energy_source = {type = "void"}
centrifuge.minable = nil

-- A car that can carry a fire shield, for the fireshield probe (#194): base's has no grid.
local grid_car = table.deepcopy(data.raw.car.car)
grid_car.name = "tn-probe-grid-car"
grid_car.equipment_grid = "medium-equipment-grid"
grid_car.minable = nil

data:extend{car, flying, grid_car, tree, shotgun_turret, centrifuge,
  target(data.raw.container["steel-chest"], "tn-probe-blast-target", "explosion"),
  target(data.raw.container["steel-chest"], "tn-probe-heat-target", "fire"),
  target(data.raw.car.car, "tn-probe-target-car")}

-- A recycler a hundred times as fast that needs no power and keeps what it makes, for the
-- siterecycle probe (#193).
if mods["recycler"] then
  local recycler = table.deepcopy(data.raw.furnace.recycler)
  recycler.name = "tn-probe-fast-recycler"
  recycler.crafting_speed = 100 * recycler.crafting_speed
  recycler.energy_source = {type = "void"}
  recycler.vector_to_place_result = nil
  recycler.minable = nil
  data:extend{recycler}
end
