-- The test sites' items and recipes. The recycler builds its recipes in its data-updates.lua, so it
-- takes only what the data stage defines (#193). The sites themselves, and the detonation-* items
-- and recipes, which it must not take, are in data-nukes-buildings.lua, which data-updates.lua
-- loads: until then place_result names an entity that does not exist yet.
data:extend{
  {
    type = "recipe",
    name = "nuclear-test-site",
    enabled = false,
    energy_required = 120,
    ingredients =
    {
      {type = "item", name = "steel-plate", amount = 200},
      {type = "item", name = "concrete", amount = 200},
      {type = "item", name = "advanced-circuit", amount = 25},
      {type = "item", name = "accumulator", amount = 5}
    },
    results = {{type = "item", name = "nuclear-test-site", amount = 1}}
  },
  {
    type = "recipe",
    name = "fusion-test-site",
    enabled = false,
    energy_required = 120,
    ingredients =
    {
      {type = "item", name = "steel-plate", amount = 2000},
      {type = "item", name = "refined-concrete", amount = 2000},
      {type = "item", name = "processing-unit", amount = 25},
      {type = "item", name = "accumulator", amount = 50}
    },
    results = {{type = "item", name = "fusion-test-site", amount = 1}}
  },
  {
    type = "item",
    name = "nuclear-test-site",
    icon = "__true-nukes-refreshed__/graphics/nuclear-test-building.png",
    icon_size = 64, icon_mipmaps = 1,
    subgroup = "defensive-structure",
    order = "e[nuke]-a[nuclear-test-site]",
    place_result = "nuclear-test-site",
    stack_size = 1
  },
  {
    type = "item",
    name = "fusion-test-site",
    icon = "__true-nukes-refreshed__/graphics/fusion-test-building.png",
    icon_size = 64, icon_mipmaps = 1,
    subgroup = "defensive-structure",
    order = "e[nuke]-b[fusion-test-site]",
    place_result = "fusion-test-site",
    stack_size = 1
  }
}
