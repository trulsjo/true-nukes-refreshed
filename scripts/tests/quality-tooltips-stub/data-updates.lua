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
