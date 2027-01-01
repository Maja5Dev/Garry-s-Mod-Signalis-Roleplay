CLASS.name = "Imperial Replika"
CLASS.faction = FACTION_EMPIRE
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
		hullMaxs = Vector(12, 12, 74),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

AddOutfit("female", "ir", {}, 1)
AddOutfit("female", "ir", {[10] = 1}, 1) -- halo
AddOutfit("male", "sera", {}, 1)
AddOutfit("male", "sera", {[2] = 1, [4] = 1, [5] = 1}, 1) -- headgear, armor and gear
AddOutfit("male", "sora", {}, 1)
AddOutfit("male", "sora", {[2] = 1, [4] = 1}, 1) -- headgear and armor

CLASS.health = 115
CLASS.physical_damage_taken = 0.7
CLASS.bullet_damage_taken = 0.7
CLASS.mental_strength = 1.1
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1.1
CLASS.ladder_speed = 1.25
CLASS.jump_power = 1.15
CLASS.max_stamina = 2.15
CLASS.add_max_weight = 7
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[Imperial Army
- Replika -
Type: IR, SERA and SORA units]]
}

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

CLASS_REPLIKA_IMPERIAL = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	ix.class.GiveArmor(character, "armor_replika")
end
