CLASS.name = "Special Replika"
CLASS.faction = FACTION_REPLIKA
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false
CLASS.isBioresonant = false

CLASS.models = {}

local function AddOutfit(gender, model, groups, hairs)
	ix.class.AddOutfit(CLASS.models, {
		mdl = "models/maya/" .. model .. ".mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 72),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

-- units that there is only one of, whoever gets the whitelist can pick between them
AddOutfit("female", "shortwave", {}, 2)
AddOutfit("female", "shortwave", {[11] = 1}, 2) -- snow jacket
AddOutfit("female", "anna", {}, 1)
AddOutfit("female", "anna", {[10] = 1}, 1) -- skirt
AddOutfit("female", "adda", {}, 1)
AddOutfit("female", "atra", {}, 1)
AddOutfit("female", "disir", {}, 1)
AddOutfit("female", "wugr", {}, 1)
AddOutfit("female", "wugr", {[10] = 1, [11] = 1}, 1) -- crown and medals

CLASS.health = 115
CLASS.physical_damage_taken = 0.7
CLASS.bullet_damage_taken = 0.7
CLASS.mental_strength = 1
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1.05
CLASS.ladder_speed = 1.25
CLASS.jump_power = 1.15
CLASS.max_stamina = 2
CLASS.add_max_weight = 7
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {""}

CLASS.talkPitch = 98
CLASS.talkSpeed = 0.97
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_lstr.wav",
		volume = 1,
		sndLevel = 105,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 62,
	pitch = 96
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 4
CLASS.min_weapon_knowledge = 2
CLASS.max_weapon_knowledge = 7
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 3

CLASS_REPLIKA_SPECIAL = CLASS.index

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
end
