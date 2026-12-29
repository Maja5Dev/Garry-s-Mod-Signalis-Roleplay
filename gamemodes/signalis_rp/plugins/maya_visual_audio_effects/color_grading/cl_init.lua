
ix.option.Add("colorGradingEnabled", ix.type.bool, true, {
	category = "Visual Effects"
})

local colorModify = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0
}

-- before the pixelation, so the colors get pixels like everything else
hook.Add("PrePixelationEffect", "ixColorGradingEffect", function()
	if !ix.config.Get("colorGradingEnabled", true) or !ix.option.Get("colorGradingEnabled", true) then return end

	colorModify["$pp_colour_brightness"] = ix.config.Get("colorGradingBrightness", -0.05)
	colorModify["$pp_colour_contrast"] = ix.config.Get("colorGradingContrast", 1)
	colorModify["$pp_colour_colour"] = ix.config.Get("colorGradingSaturation", 1)
	colorModify["$pp_colour_mulr"] = ix.config.Get("colorGradingRed", 0)
	colorModify["$pp_colour_mulg"] = ix.config.Get("colorGradingGreen", 0)
	colorModify["$pp_colour_mulb"] = ix.config.Get("colorGradingBlue", 0)

	DrawColorModify(colorModify)
end)
