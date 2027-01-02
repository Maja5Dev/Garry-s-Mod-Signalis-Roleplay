local PLUGIN = PLUGIN

PLUGIN.name = "Performance"
PLUGIN.author = "Maya"
PLUGIN.description = "Hides objects that are too small to matter from far away and limits the render distance, for better FPS."
PLUGIN.license = [[meow]]

ix.config.Add("performanceEnabled", true, "Whether players can hide far away objects and limit their render distance", nil, {
	category = "Performance"
})
ix.config.Add("performanceMinDistance", 3000, "The lowest render distance that players can use", nil, {
	data = {min = 1000, max = 16000},
	category = "Performance"
})

ix.option.Add("performanceCulling", ix.type.array, "medium", {
	category = "Performance",
	populate = function()
		return {
			off = L("performanceOff"),
			low = L("performanceLow"),
			medium = L("performanceMedium"),
			high = L("performanceHigh")
		}
	end
})
ix.option.Add("performanceWalls", ix.type.bool, true, {
	category = "Performance"
})
ix.option.Add("performanceRenderDistance", ix.type.number, 6000, {
	category = "Performance", min = 0, max = 16000
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_walls.lua")
ix.util.Include("cl_culling.lua")
ix.util.Include("cl_distance.lua")
ix.util.Include("cl_profiler.lua")
ix.util.Include("cl_test.lua")
