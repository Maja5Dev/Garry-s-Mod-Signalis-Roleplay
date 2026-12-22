
-- Helix's skin already uses Signalis sounds for rollover, press and notify; this swaps the last one, the whoosh played
-- when switching menu tabs. Runs after Helix's skin, so this definition wins.
sound.Add({
	name = "Helix.Whoosh",
	channel = CHAN_STATIC,
	volume = 0.4,
	level = 80,
	pitch = {98, 102},
	sound = "eternalis/ui/scifi_tone_bright_dry.wav"
})
