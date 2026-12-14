-- Nuclear tests are counted per force and never spent, as in True Nukes 1.1 (#115):
-- storage.nuclearTests[force.index][packName] is how many detonations of that test pack's warhead
-- the force's test sites have made. A technology the TN-nuclear-tests mod-data lists
-- (prototypes/nukes/data-nukes-tests.lua) completes once each of its tests is done and its
-- prerequisites are researched, whichever comes last. Where another mod has replaced its scripted
-- research trigger with one that is not scripted, the tests do not govern it; one replaced by
-- another scripted trigger they still do.

local function testsOf(technology)
  local trigger = technology.prototype.research_trigger
  if not (trigger and trigger.type == "scripted") then return nil end
  local record = prototypes.mod_data["TN-nuclear-tests"]
  return record and record.data[technology.name]
end

local function testCounts(force)
  storage.nuclearTests = storage.nuclearTests or {}
  storage.nuclearTests[force.index] = storage.nuclearTests[force.index] or {}
  return storage.nuclearTests[force.index]
end

local function missingTests(force, tests)
  local counts = testCounts(force)
  local missing = {}
  for _, pack in pairs(tests) do
    if (counts[pack] or 0) < 1 then table.insert(missing, pack) end
  end
  return missing
end

-- script_trigger_research does nothing while a prerequisite is unresearched, and raises
-- on_research_finished when it researches (2.1.24, measured in #115).
local function completeIfTested(force, technology)
  local tests = testsOf(technology)
  if tests and not technology.researched and #missingTests(force, tests) == 0 then
    force.script_trigger_research(technology.name)
  end
end

local function testedTechnologies()
  local record = prototypes.mod_data["TN-nuclear-tests"]
  return record and record.data or {}
end

local function testDetonation(force, warhead)
  local packName = "test-pack" .. warhead.name .. warhead.label
  local counts = testCounts(force)
  counts[packName] = (counts[packName] or 0) + 1
  for name, _ in pairs(testedTechnologies()) do
    local technology = force.technologies[name]
    local tests = technology and testsOf(technology)
    if tests and not technology.researched then
      local listsPack = false
      for _, pack in pairs(tests) do
        if pack == packName then listsPack = true end
      end
      if listsPack then
        local missing = missingTests(force, tests)
        if #missing == 0 then
          force.script_trigger_research(technology.name)
        else
          for _, pack in pairs(missing) do
            force.print({"script-text.required-tests", 1, prototypes.item[pack].localised_name})
          end
        end
      end
    end
  end
end

-- A test made before its technology's prerequisites were researched completes it when the last
-- one finishes. Completing one by script raises this event again, which reaches the next in a
-- chain.
script.on_event(defines.events.on_research_finished, function(event)
  local force = event.research.force
  for name, _ in pairs(testedTechnologies()) do
    local technology = force.technologies[name]
    if technology and technology.prerequisites[event.research.name] then
      completeIfTested(force, technology)
    end
  end
end)

return {testDetonation = testDetonation}
