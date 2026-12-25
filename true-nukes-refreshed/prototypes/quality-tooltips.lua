-- The tooltip lines that say what quality does for a warhead, a weapon and the fire shield (#195).
local fire_shield_costs = require("__true-nukes-refreshed__.scripts.fire-shield-costs")

local function multiplier(quality)
  return quality.default_multiplier or 1 + 0.3 * quality.level
end

local function rounded(number)
  return tostring(math.floor(number + 0.5))
end

-- value_at gives the line's text for a quality's multiplier.
local function add_line(prototype, name, header, value_at)
  local values = {}
  for quality_name, quality in pairs(data.raw.quality) do
    if quality_name ~= "quality-unknown" then values[quality_name] = value_at(multiplier(quality)) end
  end
  prototype.custom_tooltip_fields = prototype.custom_tooltip_fields or {}
  table.insert(prototype.custom_tooltip_fields,
    {name = {name}, value = value_at(1), quality_header = header, quality_values = values})
end

-- Whether a prototype sets off one of our blasts, itself or through what it fires or places.
local function sets_off_blast(node, seen)
  if type(node) ~= "table" or seen[node] then return false end
  seen[node] = true
  if node.type == "script" and type(node.effect_id) == "string"
    and (node.effect_id:find("^Atomic Weapon hit") or node.effect_id:find("^Thermobaric Weapon hit")) then
    return true
  end
  for key, value in pairs(node) do
    if key == "projectile" and type(value) == "string" then
      if sets_off_blast(data.raw.projectile[value], seen)
        or sets_off_blast(data.raw["artillery-projectile"][value], seen) then return true end
    elseif key == "stream" and type(value) == "string" then
      if sets_off_blast(data.raw.stream[value], seen) then return true end
    elseif key == "place_result" then
      if sets_off_blast(data.raw["land-mine"][value], seen) then return true end
    elseif sets_off_blast(value, seen) then
      return true
    end
  end
  return false
end

local function add_blast_line(item)
  add_line(item, "true-nukes-tooltip.blast-damage", "quality-tooltip.increases",
    function(m) return {"format-percent", rounded(100 * m)} end)
end

for _, item_type in pairs({"item", "ammo", "capsule"}) do
  for _, item in pairs(data.raw[item_type]) do
    if sets_off_blast(item, {}) then add_blast_line(item) end
  end
end
-- A warhead is a part of a weapon, and sets off nothing itself.
for name, _ in pairs(warheads) do
  if name:find("^TN%-") and data.raw.item[name] then add_blast_line(data.raw.item[name]) end
end

local fire_shield = data.raw.item["fire-shield-equipment"]
if fire_shield then
  add_line(fire_shield, "true-nukes-tooltip.fire-shield-cost", "quality-tooltip.reduced-energy",
    function(m)
      return {"true-nukes-tooltip.fire-shield-cost-value",
        rounded(fire_shield_costs.thermobaric / m / 1000), rounded(fire_shield_costs.nuclear / m / 1000)}
    end)
end
