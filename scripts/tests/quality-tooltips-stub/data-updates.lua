-- Two qualities as another mod could add them: one with a default_multiplier other than its level
-- gives, and one with none, which the game gives 1 + 0.3 * level. Nothing leads to either.
if mods["quality"] then
  local function add(name, level, multiplier)
    local quality = table.deepcopy(data.raw.quality.legendary)
    quality.name = name
    quality.level = level
    quality.default_multiplier = multiplier
    quality.next = nil
    data:extend{quality}
  end
  add("tn-test-multiplier", 9, 4)
  add("tn-test-level", 4, nil)
end

-- Two warheads as another mod could add them, whose names say nothing of what they do: one with a
-- blast of True Nukes', and one with an effect of its own.
local function add_warhead(name, effect_id)
  local item = table.deepcopy(data.raw.item["TN-warhead-20--1"])
  item.name = name
  data:extend{item}
  warheads[name] = {final_effect = {{type = "script", effect_id = effect_id}}}
end
add_warhead("tn-test-armed", "Atomic Weapon hit 20t")
add_warhead("TN-warhead-test-dud", "tn-test-dud hit")
