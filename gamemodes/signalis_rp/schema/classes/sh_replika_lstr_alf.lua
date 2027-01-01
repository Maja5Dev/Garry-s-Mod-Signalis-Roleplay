CLASS.name = "ALF Deserter LSTR"
CLASS.faction = FACTION_ALF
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
		hullMaxs = Vector(12, 12, 70),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

-- 0 is Body, 2 is Headgear, 3 is Mask and 4 is Armor, the ones after 9 depend on the model
AddOutfit("female", "alf_lstr", {}, 1) -- armor and a backpack
AddOutfit("female", "alf_lstr", {[2] = 2, [4] = 2}, 1) -- helmet and a plate carrier
AddOutfit("female", "alf_lstr", {[0] = 1, [2] = 5, [4] = 1}, 1) -- field uniform with a hood

CLASS.health = 115
CLASS.physical_damage_taken = 0.7
CLASS.bullet_damage_taken = 0.7
CLASS.mental_strength = 1.4
CLASS.hunger = 0.76
CLASS.thirst = 0.76
CLASS.speed = 1.1
CLASS.ladder_speed = 1.25
CLASS.jump_power = 1.15
CLASS.max_stamina = 2.15
CLASS.add_max_weight = 7
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[Anarchist Liberation Front
- Deserter LSTR -
Type: LSTR combat engineer]],

	[[LSTR units who left their crews, or lost them. The Front trusts them with the work nobody comes back from.]]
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

CLASS.weapon_knowledge = 3
CLASS.min_weapon_knowledge = 1
CLASS.max_weapon_knowledge = 6
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 4

CLASS_REPLIKA_LSTR_ALF = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	ix.class.GiveArmor(character, "armor_lstr")
end
