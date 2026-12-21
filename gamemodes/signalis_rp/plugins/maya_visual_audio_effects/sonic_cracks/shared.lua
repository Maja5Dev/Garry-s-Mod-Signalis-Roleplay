
ix.lang.AddTable("english", {
	optSonicCracksEnabled = "Enable sonic cracks",
})

ix.config.Add("sonicCracksEnabled", true, "Whether or to adds audible sonic cracks to gunshots.", nil, {
	category = "Sound Effects"
})

sound.Add(
	{
		name = "sonic_Crack.Light",
		channel = CHAN_ITEM,
		volume = 1.0,
		level = 80,
		sound = {
			"cracks/light/light_crack_01.ogg",
			"cracks/light/light_crack_02.ogg",
			"cracks/light/light_crack_03.ogg",
			"cracks/light/light_crack_04.ogg",
			"cracks/light/light_crack_05.ogg",
			"cracks/light/light_crack_06.ogg",
			"cracks/light/light_crack_06.ogg",
			"cracks/light/light_crack_07.ogg",
			"cracks/light/light_crack_08.ogg",
			"cracks/light/light_crack_09.ogg"
		}
	}
)

sound.Add(
	{
		name = "sonic_Crack.Medium",
		channel = CHAN_ITEM,
		volume = 1.0,
		level = 80,
		sound = {
			"cracks/medium/med_crack_01.ogg",
			"cracks/medium/med_crack_02.ogg",
			"cracks/medium/med_crack_03.ogg",
			"cracks/medium/med_crack_04.ogg",
			"cracks/medium/med_crack_05.ogg",
			"cracks/medium/med_crack_06.ogg",
			"cracks/medium/med_crack_06.ogg",
			"cracks/medium/med_crack_07.ogg",
			"cracks/medium/med_crack_08.ogg",
			"cracks/medium/med_crack_09.ogg"
		}
	}
)

sound.Add(
	{
		name = "sonic_Crack.Heavy",
		channel = CHAN_ITEM,
		volume = 1.0,
		level = 80,
		sound = {
			"cracks/heavy/heav_crack_01.ogg",
			"cracks/heavy/heav_crack_02.ogg",
			"cracks/heavy/heav_crack_03.ogg",
			"cracks/heavy/heav_crack_04.ogg",
			"cracks/heavy/heav_crack_05.ogg",
			"cracks/heavy/heav_crack_06.ogg",
			"cracks/heavy/heav_crack_06.ogg",
			"cracks/heavy/heav_crack_07.ogg",
			"cracks/heavy/heav_crack_08.ogg",
			"cracks/heavy/heav_crack_09.ogg"
		}

	}
)

sound.Add(
	{
		name = "sonic_Crack.Distant",
		channel = CHAN_ITEM,
		volume = 1.0,
		level = 150,
		pitch = {100, 0},
		sound = {
			"cracks/distant/dist_crack_01.ogg",
			"cracks/distant/dist_crack_02.ogg",
			"cracks/distant/dist_crack_03.ogg",
			"cracks/distant/dist_crack_04.ogg",
			"cracks/distant/dist_crack_05.ogg",
			"cracks/distant/dist_crack_06.ogg",
			"cracks/distant/dist_crack_06.ogg",
			"cracks/distant/dist_crack_07.ogg",
			"cracks/distant/dist_crack_08.ogg",
			"cracks/distant/dist_crack_09.ogg",
			"cracks/distant/dist_crack_10.ogg",
			"cracks/distant/dist_crack_11.ogg",
			"cracks/distant/dist_crack_12.ogg",
			"cracks/distant/dist_crack_13.ogg",
			"cracks/distant/dist_crack_14.ogg",
			"cracks/distant/dist_crack_15.ogg",
			"cracks/distant/dist_crack_16.ogg",
			"cracks/distant/dist_crack_17.ogg"
		}
	}
)

-- Addon: https://steamcommunity.com/sharedfiles/filedetails/?id=1197226439
-- Creator: https://steamcommunity.com/profiles/76561198001997916
