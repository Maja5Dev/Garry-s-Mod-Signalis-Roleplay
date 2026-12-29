local PLUGIN = PLUGIN

PLUGIN.name = "UI Scale"
PLUGIN.author = "Maya"
PLUGIN.description = "Makes the interface bigger on high resolutions, with an option to change its size."

ix.lang.AddTable("english", {
	optUiScale = "Interface size",
	optdUiScale = "How big the text, inventory and status icons are. Open menus change once they are opened again."
})

if (SERVER) then return end

ix.option.Add("uiScale", ix.type.number, 1, {
	category = "appearance", min = 0.8, max = 1.5, decimals = 2,
	OnChanged = function()
		-- not for every step of the slider
		timer.Create("ixUIScale", 0.3, 1, function()
			hook.Run("LoadFonts", ix.config.Get("font"), ix.config.Get("genericFont"))
		end)
	end
})

-- For everything that already grows with the resolution, it only gets a bit bigger than that above 1080p
function ix.util.GetUIScale()
	return ix.option.Get("uiScale", 1) * (1 + 0.1 * math.Clamp((ScrH() - 1080) / 360, 0, 1))
end

-- For sizes in pixels that were made for 1080p
function ix.util.UIScale(size)
	return math.Round(size * math.max(ScrH() / 1080, 1) * ix.option.Get("uiScale", 1))
end

-- these have the same size on every resolution, the other fonts use ScreenScale
local FIXED_FONTS = {
	ixMenuButtonLabelFont = true,
	ixToolTipText = true,
	ixMonoSmallFont = true,
	ixMonoMediumFont = true,
	ixBigFont = true,
	ixMediumFont = true,
	ixMediumLightFont = true,
	ixMediumLightBlurFont = true,
	ixGenericFont = true,
	ixIconsSmall = true,
	ixIconsMedium = true,
	ixIconsBig = true,
	ixSignalisSmall = true,
	ixSignalisMedium = true
}

-- Runs a function that creates fonts, and makes all of them bigger
function ix.util.CreateScaledFonts(callback)
	local createFont = surface.CreateFont

	surface.CreateFont = function(name, data)
		if (FIXED_FONTS[name]) then
			data.size = ix.util.UIScale(data.size)
		-- the ones in the world and the intro stay like they are
		elseif (!name:find("^ix3D2D") and !name:find("^ixIntro")) then
			data.size = math.Round(data.size * ix.util.GetUIScale())
		end

		createFont(name, data)
	end

	-- even with an error the original has to come back
	ProtectedCall(callback)
	surface.CreateFont = createFont
end

function PLUGIN:LoadFonts()
	if (KAHS_CreateFonts) then
		KAHS_CreateFonts()
	end
end
