local PLUGIN = PLUGIN

PLUGIN.name = "Visual and audio Effects"
PLUGIN.author = "Maya"
PLUGIN.description = "Many different visual and audio effects"

ix.util.Include("bullet_light/shared.lua")
ix.util.Include("bullet_light/sv_init.lua")

ix.util.Include("color_grading/shared.lua")
ix.util.Include("color_grading/cl_init.lua")

ix.util.Include("dynamic_light/shared.lua")
ix.util.Include("dynamic_light/cl_init.lua")

ix.util.Include("gear_sounds/shared.lua")
ix.util.Include("gear_sounds/sv_init.lua")

ix.util.Include("item_sounds/shared.lua")
ix.util.Include("item_sounds/cl_init.lua")
ix.util.Include("item_sounds/sv_init.lua")

ix.util.Include("filmgrain/shared.lua")
ix.util.Include("filmgrain/cl_init.lua")

ix.util.Include("low_health_effects/shared.lua")
ix.util.Include("low_health_effects/cl_init.lua")
ix.util.Include("low_health_effects/sv_init.lua")

ix.util.Include("music/shared.lua")
ix.util.Include("music/cl_init.lua")
ix.util.Include("music/sv_init.lua")

ix.util.Include("pixelation/shared.lua")
ix.util.Include("pixelation/cl_init.lua")

ix.util.Include("smooth_out_stairs/shared.lua")
ix.util.Include("smooth_out_stairs/cl_init.lua")

ix.util.Include("sonic_cracks/shared.lua")
ix.util.Include("sonic_cracks/cl_init.lua")
ix.util.Include("sonic_cracks/sv_init.lua")

ix.util.Include("stamina/shared.lua")
ix.util.Include("stamina/cl_init.lua")

ix.util.Include("ui_sounds/cl_init.lua")

ix.util.Include("view_impact/shared.lua")
ix.util.Include("view_impact/cl_init.lua")

ix.util.Include("view_sway/shared.lua")
ix.util.Include("view_sway/cl_init.lua")

ix.util.Include("vignette/shared.lua")
ix.util.Include("vignette/cl_init.lua")
