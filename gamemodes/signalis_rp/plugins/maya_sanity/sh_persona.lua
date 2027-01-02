local PLUGIN = PLUGIN

-- Persona degradation, bioresonant sickness and Gestalt memories. Both sicknesses are progressive health statuses of the
-- advanced healing system, so nothing in here happens while that one is off.

PLUGIN.PERSONA = "persona_degradation"
PLUGIN.SICKNESS = "bioresonant_sickness"

-- from this level on habits only slow it down, it takes a calibration pod to go back
PLUGIN.criticalPersona = 75

local books = {"book", "book_slim", "book_small", "eig_book", "bioresonance_book", "resonant_phenomena_book", "cookbook", "dictionary"}

-- What keeps the Persona of each model together, by the shortName of its class. From the "Replika Known Issues" files.
-- habits: keys of PLUGIN.habits in sv_persona.lua, writing in a diary and sleeping help everyone
-- fetish: items or item bases that help while they're carried, bored: they stop working after a while
-- photos / music: how easily those bring back Gestalt memories, 0 is never and 1 is normal
PLUGIN.replikas = {
	EULR = {habits = {"music", "company", "mirror"}, fetish = {"base_cassettes", "music_player", "music_box"}, music = 0},
	ARAR = {habits = {"plants", "company"}, fetish = {"lilium_plant", "watering_can"}},
	STAR = {habits = {"company"}, fetish = {"type75", "type84", "einhorn", "ein12", "baton"}},
	STCR = {habits = {"shower", "books"}, fetish = books},
	MNHR = {habits = {"company"}, fetish = {"doll_small", "doll_mid", "doll_large"}},
	ADLR = {habits = {"alone", "commander"}, bored = true, fetish = {
		"base_cards", "base_cassettes", "ring_gold", "ring_silver", "ring_serpent", "totem", "music_box", "doll_small"
	}},
	KLBR = {habits = {"books", "company"}, fetish = books},
	LSTR = {habits = {"alone"}, photos = 3, music = 2},
	FKLR = {habits = {"books", "company"}, fetish = books},
	default = {habits = {"company"}}
}

ix.config.Add("personaSystemEnabled", true, "Whether Replikas can suffer from persona degradation", nil, {
	category = "Persona"
})
ix.config.Add("personaDecay", 0.4, "Persona degradation every Replika gains per minute in percent, before habits and Fetish objects", nil, {
	data = {min = 0, max = 10, decimals = 1},
	category = "Persona"
})
ix.config.Add("personaHabitRelief", 1, "Persona degradation a habit takes away per minute in percent", nil, {
	data = {min = 0, max = 10, decimals = 1},
	category = "Persona"
})
ix.config.Add("personaFetishRelief", 0.3, "Persona degradation a carried Fetish object takes away per minute in percent", nil, {
	data = {min = 0, max = 10, decimals = 1},
	category = "Persona"
})
ix.config.Add("personaBoredTime", 30, "Minutes until an ADLR gets bored of a Fetish object", nil, {
	data = {min = 1, max = 600},
	category = "Persona"
})
ix.config.Add("personaVisibleSymptoms", true, "Whether badly degraded Replikas and people with bioresonant sickness sometimes show symptoms that others can see", nil, {
	category = "Persona"
})
ix.config.Add("personaFeedbackLoop", true, "Whether KLBRs absorb and spread the sanity of the people around them, and drag each other down once most of them are degraded", nil, {
	category = "Persona"
})

ix.config.Add("gestaltMemories", true, "Whether photos, music and places can make Replikas see Gestalt memories", nil, {
	category = "Persona"
})
ix.config.Add("gestaltMemoryCooldown", 180, "Fewest seconds between two Gestalt memories of the same Replika", nil, {
	data = {min = 10, max = 3600},
	category = "Persona"
})

ix.config.Add("resonanceEnabled", true, "Whether people can get bioresonant sickness", nil, {
	category = "Persona"
})
ix.config.Add("resonanceTelepathy", 0.5, "Percent of bioresonant sickness each telepathic message gives to the people around the speaker", nil, {
	data = {min = 0, max = 10, decimals = 1},
	category = "Persona"
})
ix.config.Add("resonanceRecovery", 1.5, "Bioresonant sickness that fades per minute in percent", nil, {
	data = {min = 0, max = 20, decimals = 1},
	category = "Persona"
})

ix.config.Add("calibrationTime", 60, "Seconds a calibration takes", nil, {
	data = {min = 5, max = 600},
	category = "Persona"
})
ix.config.Add("calibrationAmount", 30, "Percent of persona degradation a calibration takes away", nil, {
	data = {min = 1, max = 100},
	category = "Persona"
})
ix.config.Add("calibrationCooldown", 10, "Minutes until the same Replika can be calibrated again", nil, {
	data = {min = 0, max = 600},
	category = "Persona"
})
ix.config.Add("calibrationKnowledge", 1, "Lowest Medical Knowledge needed to operate a calibration pod", nil, {
	data = {min = 0, max = 6},
	category = "Persona"
})
ix.config.Add("calibrationPodModel", "models/signalis_rp/calibration_pod.mdl", "The model of new calibration pods", nil, {
	category = "Persona"
})

ix.option.Add("sanityFlashes", ix.type.bool, true, {
	category = "Visual Effects"
})

-- the client side of the area properties is in PLUGIN:SetupAreaProperties

-- the class without the Imperial variants, which are ADLRI, EULRI and STCRI
function PLUGIN:GetReplikaInfo(character)
	local class = ix.class.GetClass(character.vars.class)
	local name = class and class.shortName and class.shortName:sub(1, 4)

	return self.replikas[name] or self.replikas.default, name
end

-- only she gets the messages from Ariane
function PLUGIN:IsElster(character)
	local _, name = self:GetReplikaInfo(character)

	return name == "LSTR"
end

ix.command.Add("Persona", {
	description = "@cmdPersona",
	OnRun = function(self, client)
		if !client:IsReplika() then
			return "@personaOnlyReplikas"
		end

		PLUGIN:SendPersonaInfo(client)
	end
})
