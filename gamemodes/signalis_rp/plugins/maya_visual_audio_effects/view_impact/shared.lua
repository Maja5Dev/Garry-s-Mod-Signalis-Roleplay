
ix.lang.AddTable("english", {
	optViewImpactEnabled = "Enable view impacts",
	optViewImpactIntensity = "View impact intensity",
})

ix.config.Add("viewImpactEnabled", true, "Whether or not the view reacts to running into walls, hitting ceilings, jumping and landing.", nil, {
	category = "Visual Effects"
})
