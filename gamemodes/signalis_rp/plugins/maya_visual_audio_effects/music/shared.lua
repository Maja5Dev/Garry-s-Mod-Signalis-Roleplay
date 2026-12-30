
ix.lang.AddTable("english", {
	optMusicSystemEnabled = "Enable music",
	optMusicSystemVolume = "Music volume",
})

ix.config.Add("musicSystemEnabled", true, "Whether or not to enable the music system", nil, {
	category = "Music"
})

local path = "eternalis/signalis_ost/"

SIGNALIS_MUSIC_TRACKLIST = {
	-- casual ones
	{ name = "Turned Around", 			sound = path.."1_turned_around.mp3", 			volume = 1, length = 125 },
	{ name = "Safe Room", 				sound = path.."2_safe_room.mp3", 				volume = 1, length = 77.5 },
	{ name = "Double Back", 			sound = path.."4_double_back.mp3", 				volume = 1, length = 204.27 },
	{ name = "Double Back VHS ver.", 	sound = path.."48_double_back_vhs_ver.mp3", 	volume = 1, length = 204.27 },
	{ name = "Mnhr", 					sound = path.."12_mnhr.mp3", 					volume = 1, length = 165.6 },
	{ name = "Dowsing", 				sound = path.."15_dowsing.mp3", 				volume = 1, length = 72 },
	{ name = "Crepuscular", 			sound = path.."54_crepuscular.mp3", 			volume = 1, length = 125.5 },
	{ name = "3000 Cycles", sound = path.."37_3000_cycles_i_missed_you.mp3", volume = 1, length = 91 },
	{ name = "Orrery", sound = path.."21_orrery.mp3", volume = 1, length = 115.6 },
	{ name = "Ewige Wiederkunft", sound = path.."22_ewige_wiederkunft.mp3", volume = 1, length = 144 },
	{ name = "Eulenlieder", sound = path.."20_eulenlieder_extended.mp3", volume = 1, length = 328 },
	{ name = "Die Toteninsel", sound = path.."35_die_toteninsel_emptiness.mp3", volume = 1, length = 156.2 },

	-- more sad or scary or intense, the only ones that play at low sanity
	{ name = "Ritual", 					sound = path.."11_ritual.mp3", 					volume = 1, tense = true, length = 145.5 },
	{ name = "Adler", 					sound = path.."14_adler.mp3", 					volume = 1, tense = true, length = 168.3 },
	{ name = "Sea Smoke", 				sound = path.."32_sea_smoke.mp3", 				volume = 1, tense = true, length = 74.6 },
	{ name = "Teeth", sound = path.."47_teeth.mp3", volume = 1, tense = true, length = 94.6 },
	{ name = "Bodies", sound = path.."16_bodies.mp3", volume = 1, tense = true, length = 86 },
	{ name = "Misremembered", sound = path.."26_misremembered.mp3", volume = 1, tense = true, length = 123 },
}
