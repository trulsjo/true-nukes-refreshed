data.raw["utility-constants"]["default"].main_menu_simulations.nuke_many_2t =
  {
    checkboard = false,
    save = "__base__/menu-simulations/menu-simulation-biter-base.zip",
    length = 60 * 12,
    mods = {"true-nukes-refreshed", "warheads-refreshed"},
    init =
    [[
    local logo = game.surfaces.nauvis.find_entities_filtered{name = "factorio-logo-11tiles", limit = 1}[1]
    logo.destructible = true
    logo.health = 1
    game.simulation.camera_position = {logo.position.x, logo.position.y+9.75}
    center = {logo.position.x, logo.position.y+9.75}
    game.simulation.camera_zoom = 1
    game.tick_paused = false
    game.surfaces.nauvis.daytime = 0
    game.forces.enemy.set_evolution_factor(1)

    game.surfaces[1].create_entity{name = "cannon-shell-atomic-2t", position = {center[1]-80, center[2]-80}, force = "player", target = {center[1]-10, center[2]-15}, speed = 1}

    game.surfaces[1].create_entity{name = "cannon-shell-atomic-2t", position = {center[1], center[2]-200}, force = "player", target = {center[1]+10, center[2]-6}, speed = 1}

  ]]
  }















