
-- The vignette from Breach 2

ix.option.Add("vignetteEffectEnabled", ix.type.bool, true, {
	category = "Visual Effects"
})

ix.option.Add("vignetteEffectAlpha", ix.type.number, 160, {
	category = "Visual Effects", min = 10, max = 255
})

-- comes with the game, it's only dark in one corner so it's drawn once for each of them
local material = Material("vgui/zoom")

-- after the pixelation, so the gradient stays smooth
hook.Add("PostPixelationEffect", "ixVignetteEffect", function()
	if !ix.option.Get("vignetteEffectEnabled", true) then return end

	local w, h = ScrW(), ScrH()
	local x, y = w / 2, h / 2

	surface.SetDrawColor(0, 0, 0, ix.option.Get("vignetteEffectAlpha", 160))
	surface.SetMaterial(material)

	-- moved by a pixel, or there would be gaps at the edges of the screen
	surface.DrawTexturedRectRotated(x, y - 1, w, h, 0)
	surface.DrawTexturedRectRotated(x - 1, y, w, h, 180)
	surface.DrawTexturedRectRotated(x - 1, y - 1, h, w, 90)
	surface.DrawTexturedRectRotated(x, y, h, w, -90)
end)
