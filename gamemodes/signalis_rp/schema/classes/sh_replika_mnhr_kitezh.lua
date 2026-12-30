CLASS.name = "Kitezh War Replika MNHR"
CLASS.faction = FACTION_KITEZH
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false
CLASS.isBioresonant = false

CLASS.models = {}

local function AddOutfit(gender, model, groups, hairs)
	ix.class.AddOutfit(CLASS.models, {
		mdl = "models/maya/" .. model .. ".mdl",
		hullMins = Vector(-20, -20, 0),
		hullMaxs = Vector(20, 20, 100),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

-- 0 is Body, 2 is Headgear, 3 is Mask and 4 is Armor, the ones after 9 depend on the model
AddOutfit("female", "vance_mnhr", {}, 1) -- closed faceplate
AddOutfit("female", "vance_mnhr", {[10] = 1}, 1) -- open faceplate

CLASS.health = 200
CLASS.physical_damage_taken = 0.9
CLASS.bullet_damage_taken = 0.75
CLASS.mental_strength = 1.4
CLASS.hunger = 0.95
CLASS.thirst = 0.95
CLASS.speed = 0.82
CLASS.ladder_speed = 1
CLASS.jump_power = 0.7
CLASS.max_stamina = 1.75
CLASS.add_max_weight = 15
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[Kitezh Navy
- War Replika MNHR -
Type: MNHR heavy assault unit]],

	[[A mining unit rebuilt for war. She walks through a bulkhead first, and the Marines follow through the hole.]]
}

CLASS.talkPitch = 103
CLASS.talkSpeed = 0.85
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_mnhr.wav",
		volume = 1,
		sndLevel = 105,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 62,
	pitch = 97
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 3
CLASS.min_weapon_knowledge = 1
CLASS.max_weapon_knowledge = 5
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 2

CLASS_REPLIKA_MNHR_KITEZH = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
