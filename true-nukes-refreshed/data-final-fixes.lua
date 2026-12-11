
table.insert(water_tile_type_names, "nuclear-shallow")
table.insert(water_tile_type_names, "nuclear-crater")
table.insert(water_tile_type_names, "nuclear-deep")
table.insert(water_tile_type_names, "nuclear-crater-shallow-fill")
table.insert(water_tile_type_names, "nuclear-deep-shallow-fill")
table.insert(water_tile_type_names, "nuclear-deep-fill")

-- Landfill goes on the crater tiles, as in 1.1, where it had no tile_condition (#112).
local crater_tiles = {"nuclear-shallow", "nuclear-crater", "nuclear-deep", "nuclear-crater-shallow-fill",
  "nuclear-deep-shallow-fill", "nuclear-deep-fill"}
local landfill = data.raw.item["landfill"]
local landfill_tiles = landfill and landfill.place_as_tile and landfill.place_as_tile.tile_condition
-- With no list, landfill already goes on every tile its place_as_tile.condition allows, as base's
-- stone-brick and concrete do, which have none; a list made here would refuse all the others.
if landfill_tiles then
  for _, name in pairs(crater_tiles) do
    local listed = false
    for _, tile in pairs(landfill_tiles) do
      if tile == name then listed = true break end
    end
    if not listed then table.insert(landfill_tiles, name) end
  end
end

if(settings.startup["enable-medium-atomics"].value and settings.startup["enable-nuclear-tests"].value) then
  -- data.raw.technology["atomic-bomb"].research_trigger = {type = "scripted", trigger_description = "Detonate a 20t test pack"}
  data.raw.technology["atomic-bomb"].research_trigger = {type = "craft-item", item = "test-pack-atomic-20t-1", count = 1}
  --data.raw.technology["atomic-bomb"].unit.ingredients = {{"test-pack-atomic-20t-1", 1}}
  --data.raw.technology["atomic-bomb"].unit.count = 1
  --data.raw.technology["atomic-bomb"].unit.time = 1
end

if mods["Atomic_Overhaul"] then
  require("compatibility.atomic-overhaul-final-fixes")
end

if mods["Krastorio2"] then
  require("compatibility.K2-final-fixes")
end

if mods["space-exploration"] then
  require("compatibility.SE-final-fixes")
end

if mods["apm_nuclear_ldinc"] then
  require("compatibility.APM-final-fixes")
end
