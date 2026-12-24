-- A quality another mod adds in its data-updates.lua, which runs after True Nukes' own, for the
-- sitecountdown probe (#193). Nothing leads to it, so no craft gives it.
if mods["quality"] then
  local quality = table.deepcopy(data.raw.quality.legendary)
  quality.name = "tn-probe-quality"
  quality.level = 7
  quality.next = nil
  data:extend{quality}
end
