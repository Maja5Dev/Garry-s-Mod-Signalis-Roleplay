CLASS.name = "KASR Replika"
CLASS.shortName = "KASR"
CLASS.faction = FACTION_REPLIKA
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = true
CLASS.isBioresonant = false

CLASS.models = {}

local function AddOutfit(gender, model, groups, hairs)
	ix.class.AddOutfit(CLASS.models, {
		mdl = "models/maya/" .. model .. ".mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 75),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

AddOutfit("female", "kasr", {}, 1) -- full armor plating
AddOutfit("female", "kasr", {[10] = 1, [11] = 1, [12] = 1, [13] = 1, [14] = 1, [15] = 1, [16] = 1, [17] = 1, [18] = 1}, 1) -- without the plates

CLASS.health = 140
CLASS.physical_damage_taken = 0.7
CLASS.bullet_damage_taken = 0.55
CLASS.mental_strength = 0.9
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 0.9
CLASS.ladder_speed = 1
CLASS.jump_power = 0.9
CLASS.max_stamina = 1.7
CLASS.add_max_weight = 9
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[KASR heavily armored unit]]
}

CLASS.talkPitch = 90
CLASS.talkSpeed = 0.8
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_stcr.wav",
		volume = 1,
		sndLevel = 105,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 62,
	pitch = 87
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 4
CLASS.min_weapon_knowledge = 2
CLASS.max_weapon_knowledge = 6
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 2

CLASS_REPLIKA_KASR = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("id_card", 1, {
		skin = 6,
		name = character:GetName(),
		charId = character:GetID(),
		issued = Schema:GetSignalisDate()
	})
	ix.class.GiveArmor(character, "armor_replika")
end
