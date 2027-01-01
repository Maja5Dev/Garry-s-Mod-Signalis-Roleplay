CLASS.name = "SHBR Replika"
CLASS.shortName = "SHBR"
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
		hullMins = Vector(-13, -13, 0),
		hullMaxs = Vector(13, 13, 92),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

AddOutfit("female", "shbr", {}, 1)
AddOutfit("female", "shbr", {[2] = 1, [4] = 1, [5] = 1}, 1) -- headgear, armor and gear
AddOutfit("female", "shbr", {[2] = 1, [3] = 2, [4] = 1, [5] = 1}, 1) -- the same with a mask

CLASS.health = 130
CLASS.physical_damage_taken = 0.87
CLASS.bullet_damage_taken = 0.72
CLASS.mental_strength = 0.9
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1.04
CLASS.ladder_speed = 1.25
CLASS.jump_power = 1.32
CLASS.max_stamina = 2.05
CLASS.add_max_weight = 9
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[SHBR assault unit]]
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

CLASS_REPLIKA_SHBR = CLASS.index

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
