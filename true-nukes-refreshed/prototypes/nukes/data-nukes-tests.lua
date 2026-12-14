-- The nuclear tests a technology needs, as True Nukes 1.1 asked them with test packs in its unit
-- (#115). addTest gives the technology a scripted research trigger whose description names its
-- tests, and lists them in the TN-nuclear-tests mod-data, by which
-- scripts/nuclear-test-system.lua completes it. Each test is needed once, as 1.1's unit count and
-- amounts were 1. The unit beside the trigger stays: with a scripted trigger set, no lab
-- researches it (2.1.24, measured in #115).
local function addTest(technology, pack)
  if not data.raw["mod-data"] or not data.raw["mod-data"]["TN-nuclear-tests"] then
    data:extend{{type = "mod-data", name = "TN-nuclear-tests", data = {}}}
  end
  local tests = data.raw["mod-data"]["TN-nuclear-tests"].data
  tests[technology] = tests[technology] or {}
  local known = false
  for _, listed in pairs(tests[technology]) do
    if listed == pack then known = true end
  end
  -- A pack listed already is not listed twice, but the trigger is set again: data-final-fixes.lua
  -- calls this for atomic-bomb to put back a trigger another mod replaced in its data-updates.
  if not known then table.insert(tests[technology], pack) end

  local description = {""}
  for i, listed in pairs(tests[technology]) do
    if i > 1 then table.insert(description, "\n") end
    local tool = (data.raw.tool or {})[listed] or {}
    table.insert(description,
      {"script-text.required-tests", "1", tool.localised_name or {"item-name." .. listed}})
  end
  data.raw.technology[technology].research_trigger =
    {type = "scripted", trigger_description = description}
end

return {addTest = addTest}
