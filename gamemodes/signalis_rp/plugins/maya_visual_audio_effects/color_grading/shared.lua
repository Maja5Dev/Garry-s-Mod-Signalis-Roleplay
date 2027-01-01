
ix.lang.AddTable("english", {
	optColorGradingEnabled = "Enable color grading",
})

ix.config.Add("colorGradingEnabled", true, "Whether or not to enable the color grading.", nil, {
	category = "Visual Effects"
})

ix.config.Add("colorGradingBrightness", 0, "Brightness added to the screen, 0 is neutral. Even a bit below 0 turns dark places black.", nil, {
	data = {min = -1, max = 1, decimals = 2},
	category = "Visual Effects"
})

ix.config.Add("colorGradingContrast", 1, "Contrast of the screen, 1 is neutral.", nil, {
	data = {min = 0, max = 2, decimals = 2},
	category = "Visual Effects"
})

ix.config.Add("colorGradingSaturation", 1, "Saturation of the screen, 1 is neutral.", nil, {
	data = {min = 0, max = 2, decimals = 2},
	category = "Visual Effects"
})

ix.config.Add("colorGradingRed", 0, "How much the reds are boosted, 0 is neutral.", nil, {
	data = {min = 0, max = 2, decimals = 2},
	category = "Visual Effects"
})

ix.config.Add("colorGradingGreen", 0, "How much the greens are boosted, 0 is neutral.", nil, {
	data = {min = 0, max = 2, decimals = 2},
	category = "Visual Effects"
})

ix.config.Add("colorGradingBlue", 0, "How much the blues are boosted, 0 is neutral.", nil, {
	data = {min = 0, max = 2, decimals = 2},
	category = "Visual Effects"
})

-- From the old "Postprocessing" plugin by "this web we call life", at half the strength
