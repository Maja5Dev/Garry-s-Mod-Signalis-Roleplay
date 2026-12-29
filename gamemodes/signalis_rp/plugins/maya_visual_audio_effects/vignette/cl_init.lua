
-- The vignette from Breach 2

ix.option.Add("vignetteEffectEnabled", ix.type.bool, true, {
	category = "Visual Effects"
})

-- how dark it is with full sanity and with none left
local ALPHA_SANE = 100
local ALPHA_INSANE = 180

local alpha = ALPHA_SANE

-- comes with the game, it's only dark in one corner so it's drawn once for each of them
local material = Material("vgui/zoom")

-- after the pixelation, so the gradient stays smooth
hook.Add("PostPixelationEffect", "ixVignetteEffect", function()
	if !ix.option.Get("vignetteEffectEnabled", true) then return end

	local w, h = ScrW(), ScrH()
	local x, y = w / 2, h / 2

	-- nil when the character's sanity isn't tracked
	local client = LocalPlayer()
	local sanity = client.GetSanity and client:GetSanity() or 100

	-- sanity changes in steps, so fade to the new strength
	alpha = math.Approach(alpha, math.Remap(math.Clamp(sanity, 0, 100), 0, 100, ALPHA_INSANE, ALPHA_SANE), FrameTime() * 20)

	surface.SetDrawColor(0, 0, 0, alpha)
	surface.SetMaterial(material)

	-- moved by a pixel, or there would be gaps at the edges of the screen
	surface.DrawTexturedRectRotated(x, y - 1, w, h, 0)
	surface.DrawTexturedRectRotated(x - 1, y, w, h, 180)
	surface.DrawTexturedRectRotated(x - 1, y - 1, h, w, 90)
	surface.DrawTexturedRectRotated(x, y, h, w, -90)
end)
