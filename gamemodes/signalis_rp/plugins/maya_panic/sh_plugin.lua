local PLUGIN = PLUGIN

PLUGIN.name = "Panic"
PLUGIN.author = "Maya"
PLUGIN.description = "Gunfire, injuries, deaths and corpses scare people. Panic makes the heart race and the hands shake until they calm down."

ix.config.Add("panicEnabled", true, "Whether people can panic, needs the advanced healing system", nil, {
	category = "Panic"
})
ix.config.Add("panicMultiplier", 1, "Multiplier for how much everything scares people", nil, {
	data = {min = 0, max = 5, decimals = 1},
	category = "Panic"
})
ix.config.Add("panicCalmRate", 1.5, "Panic lost every second once it's quiet, being near calm people makes it faster", nil, {
	data = {min = 0.1, max = 10, decimals = 1},
	category = "Panic"
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
