CLASS.name = "Ash-Vulture Raider"
CLASS.faction = FACTION_VULTURE
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false
CLASS.isBioresonant = false

CLASS.models = {}

local function AddOutfit(gender, model, groups, hairs)
	ix.class.AddOutfit(CLASS.models, {
		mdl = "models/maya/" .. model .. ".mdl",
		hullMins = Vector(-10, -10, 0),
		hullMaxs = Vector(10, 10, 70),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

-- 0 is Body, 2 is Headgear, 3 is Mask and 4 is Armor, the ones after 9 depend on the model
AddOutfit("female", "vult_raider_f", {}, 1) -- poncho and a hood with a gasmask
AddOutfit("female", "vult_raider_f", {[0] = 1, [11] = 1}, 1) -- light clothes
AddOutfit("female", "vult_raider_f", {[2] = 2, [10] = 1}, 1) -- helmet and a poncho
AddOutfit("male", "vult_raider_m", {}, 1) -- gasmask and a backpack
AddOutfit("male", "vult_raider_m", {[2] = 1, [3] = 1, [12] = 1}, 1) -- beret
AddOutfit("male", "vult_raider_m", {[3] = 2}, 1) -- half mask and a backpack

CLASS.health = 100
CLASS.physical_damage_taken = 0.9
CLASS.bullet_damage_taken = 0.8
CLASS.mental_strength = 1.1
CLASS.hunger = 1
CLASS.thirst = 1
CLASS.speed = 1.05
CLASS.ladder_speed = 1.1
CLASS.jump_power = 1.05
CLASS.max_stamina = 1.4

CLASS.description = {
	[[Ash-Vultures
- Raider -
Type: Gestalt hit and run troops]],

	[[Raiders strike fast, take what is on the list and leave. The next day the same people may sell it back to its owner.]]
}

CLASS.breathing_sound = function(ply)
	if ply:IsFemale() then
		return SIGNALIS_FEMALE_BREATHING_SOUNDS
	end
end

CLASS.death_sounds = function(ply)
	if ply:IsFemale() then
		return table.Random(SIGNALIS_FEMALE_DEATH_SOUNDS)
	else
		return table.Random(SIGNALIS_MALE_DEATH_SOUNDS)
	end
end

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 2
CLASS.min_weapon_knowledge = 1
CLASS.max_weapon_knowledge = 6
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 3

CLASS_GESTALT_VULTURE_RAIDER = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
