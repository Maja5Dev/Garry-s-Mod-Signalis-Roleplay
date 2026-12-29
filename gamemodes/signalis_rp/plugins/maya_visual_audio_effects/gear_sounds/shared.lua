
-- Sounds from the "Escape From Tarkov Sounds" addon for things that were silent. Most of that addon replaces sounds of
-- the game (shots, impacts, near misses, the UI), those play without any code.

ix.config.Add("gearSoundsEnabled", true, "Whether or not landing and switching weapons can be heard.", nil, {
	category = "Sound Effects"
})

sound.Add({
	name = "MayaGear.Draw",
	channel = CHAN_AUTO,
	volume = 0.5,
	level = 60,
	pitch = {96, 104},
	sound = "ventrische/quickgrab_foley.mp3"
})

sound.Add({
	name = "MayaGear.Holster",
	channel = CHAN_AUTO,
	volume = 0.4,
	level = 60,
	pitch = {96, 104},
	sound = "ventrische/slowgrab_foley.mp3"
})
