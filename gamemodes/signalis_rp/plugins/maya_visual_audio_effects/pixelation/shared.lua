
ix.lang.AddTable("english", {
	optPixelationEffectEnable = "Enable pixelation",
	optPixelationEffectPixelSize = "Pixelation size",
})

-- Server-wide on/off; players can also turn it off for themselves.
ix.config.Add("pixelationEffectEnable", true, "Whether the pixelation effect is enabled on this server", nil, {
	category = "Visual Effects"
})

-- Addon: https://steamcommunity.com/sharedfiles/filedetails/?id=2874593084&searchtext=pixel
-- Creator: https://steamcommunity.com/id/NotSoKodya
