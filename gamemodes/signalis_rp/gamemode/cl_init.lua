
DeriveGamemode("signalis_rp_helix")

local fontSettings = {
	font = "Perfect DOS VGA 437",
	--font = "signapoke",
	extended = true,
	size = ScreenScaleH(13),
	weight = 0,
	antialias = false,
}

fontSettings.size = math.max(ScreenScaleH(13), 14)
surface.CreateFont("SignalisDocumentsFontSmall", fontSettings)

fontSettings.size = math.max(ScreenScaleH(15), 16)
surface.CreateFont("SignalisDocumentsFontMedium", fontSettings)

fontSettings.size = math.max(ScreenScaleH(18), 18)
surface.CreateFont("SignalisDocumentsFontBig", fontSettings)

-- Radio fonts
fontSettings.size = 22
surface.CreateFont("SignalisRadioText", fontSettings)

fontSettings.size = 32
surface.CreateFont("SignalisRadioBig", fontSettings)

fontSettings.size = 46
surface.CreateFont("SignalisRadioFrequency", fontSettings)

-- pokemon-dp-pro-gmod.ttf, the font files are found by the name inside of them and the game can't load the one with an é
fontSettings.font = "Pokemon DP Pro"
fontSettings.size = 36
surface.CreateFont("SignalisRadioTranscription", fontSettings)

fontSettings.size = 28
surface.CreateFont("SignalisRadioTranscriptionEmpty", fontSettings)

-- The numbers above the frequency scale
surface.CreateFont("SignalisRadioScale", {font = "Arial", size = 13, extended = true})
