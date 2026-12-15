-- The setting's value as the data stage reads it, kept where menu-simulations.ps1 finds it in the
-- dump, which holds no setting prototypes.
data:extend({{
  type = "mod-data",
  name = "menu-simulations-off",
  data = {["enable-menu-backgrounds"] = settings.startup["enable-menu-backgrounds"].value},
}})
