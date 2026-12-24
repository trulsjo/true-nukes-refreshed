-- The types a large blast leaves or finds in great numbers that have no health.
local undamageable = {
  "corpse", "fire", "explosion", "smoke-with-trigger", "sticker", "item-entity", "entity-ghost", "tile-ghost",
  "resource", "cliff", "projectile", "stream", "beam", "particle-source"
}

-- The entities in area a blast could damage. A few without health can be among them. Looking through
-- the wrecks and fires of a 15 kt blast as well takes up to a third of its script time.
local function find_targets(surface, area)
  return surface.find_entities_filtered{area = area, type = undamageable, invert = true}
end

return {
  undamageable = undamageable,
  find_targets = find_targets
}
