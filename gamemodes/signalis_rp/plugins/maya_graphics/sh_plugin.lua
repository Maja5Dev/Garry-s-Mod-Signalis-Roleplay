local PLUGIN = PLUGIN

PLUGIN.name = "Graphics"
PLUGIN.author = "Maya"
PLUGIN.description = "Makes the lamps of the map cast real shadows, with dust in their light, ambient occlusion, bloom and eyes that get used to the dark."
PLUGIN.license = [[meow]]

ix.config.Add("graphicsEnabled", true, "Whether the improved graphics are enabled on this server", nil, {
	category = "Visual Effects"
})

ix.option.Add("graphicsEnabled", ix.type.bool, true, {
	category = "Visual Effects"
})
ix.option.Add("graphicsShadows", ix.type.number, 1, {
	category = "Visual Effects", min = 0, max = 3
})
ix.option.Add("graphicsOcclusion", ix.type.number, 1, {
	category = "Visual Effects", min = 0, max = 4, decimals = 1
})
ix.option.Add("graphicsDust", ix.type.bool, true, {
	category = "Visual Effects"
})
ix.option.Add("graphicsBloom", ix.type.number, 1, {
	category = "Visual Effects", min = 0, max = 2, decimals = 1
})
ix.option.Add("graphicsAdaptation", ix.type.bool, true, {
	category = "Visual Effects"
})
ix.option.Add("graphicsNightVision", ix.type.bool, true, {
	category = "Visual Effects"
})
ix.option.Add("graphicsGlare", ix.type.bool, true, {
	category = "Visual Effects"
})
ix.option.Add("graphicsAfterimages", ix.type.bool, true, {
	category = "Visual Effects"
})
ix.option.Add("graphicsEyeIntensity", ix.type.number, 1, {
	category = "Visual Effects", min = 0.1, max = 2, decimals = 1
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_lamps.lua")
ix.util.Include("cl_eyes.lua")
ix.util.Include("cl_plugin.lua")
ix.util.Include("cl_shaders.lua")
ix.util.Include("cl_occlusion.lua")
