local PLUGIN = PLUGIN

PLUGIN.name = "PSX Rendering"
PLUGIN.author = "Vuthakral, Maya"
PLUGIN.description = "Makes the game look like it runs on a PS1, with a low resolution, 15-bit colors, dithering and choppy models."

-- Addon: PSXRender - PS1 Rendering & Effects, used with permission
-- Creator: https://steamcommunity.com/id/Vuthakral/

ix.config.Add("psxEnabled", true, "Whether the PS1 rendering is enabled on this server", nil, {
	category = "Visual Effects"
})

local function onChanged()
	PLUGIN:UpdatePSX()
end

ix.option.Add("psxEnabled", ix.type.bool, true, {
	category = "Visual Effects", OnChanged = onChanged
})
-- a list and not a slider, because every resolution that was used once keeps its textures until the game is closed
ix.option.Add("psxResolution", ix.type.array, 480, {
	category = "Visual Effects",
	populate = function()
		local entries = {}

		for _, height in ipairs({240, 360, 480, 720, 1080}) do
			entries[height] = height .. "p"
		end

		return entries
	end
})
ix.option.Add("psxColors", ix.type.bool, true, {
	category = "Visual Effects"
})
ix.option.Add("psxDither", ix.type.bool, true, {
	category = "Visual Effects"
})
ix.option.Add("psxAnimations", ix.type.bool, false, {
	category = "Visual Effects", OnChanged = onChanged
})
ix.option.Add("psxBoneSnapping", ix.type.bool, false, {
	category = "Visual Effects", OnChanged = onChanged
})
ix.option.Add("psxLowModels", ix.type.bool, true, {
	category = "Visual Effects", OnChanged = onChanged
})
ix.option.Add("psxFilterTextures", ix.type.bool, false, {
	category = "Visual Effects", OnChanged = onChanged
})
ix.option.Add("psxFilterLightmaps", ix.type.bool, true, {
	category = "Visual Effects", OnChanged = onChanged
})

ix.util.Include("cl_plugin.lua")
ix.util.Include("cl_screen.lua")
ix.util.Include("cl_bones.lua")
