
ix.lang.AddTable("english", {
	optLowHealthEffectsEnabled = "Enable low health effects.",
})

ix.config.Add("lowHealthEffectsSystemEnabled", true, "Enable the low health effects system", nil, {
	category = "Visual Effects"
})

ix.config.Add("lowHealthEffectsHealthThreshold", 25, "Low health effects threshold as percent of max health", nil, {
	data = {min = 1, max = 100},
	category = "Visual Effects"
})

ix.config.Add("lowHealthEffectsEnableHeartbeat", true, "Enable heartbeat on low health", nil, {
	category = "Visual Effects"
})

ix.config.Add("lowHealthEffectsEnableVignette", true, "Enable vignette on low health", nil, {
	category = "Visual Effects"
})

ix.config.Add("lowHealthEffectsEnableMuffleEffect", true, "Enable effect of sounds becoming muffled when low health", nil, {
	category = "Visual Effects"
})
