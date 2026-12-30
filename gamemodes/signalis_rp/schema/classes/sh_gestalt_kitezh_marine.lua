CLASS.name = "Kitezh Marine"
CLASS.faction = FACTION_KITEZH
CLASS.isDefault = true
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
AddOutfit("female", "vance_marine_f", {}, 1) -- helmet and armor
AddOutfit("female", "vance_marine_f", {[2] = 1, [4] = 1}, 1) -- uniform
AddOutfit("female", "vance_marine_f", {[2] = 3, [3] = 1}, 1) -- assault helmet and a gasmask
AddOutfit("male", "vance_marine_m", {}, 1) -- helmet and a gasmask
AddOutfit("male", "vance_marine_m", {[2] = 1, [3] = 1}, 1) -- uniform
AddOutfit("male", "vance_marine_m", {[0] = 1, [2] = 3, [4] = 2}, 1) -- field uniform with a hood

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
	[[Kitezh Navy
- Marine -
Type: Gestalt boarding troops]],

	[[The Marines of Lord-Admiral Vance raid the outposts of the Choir, the Nation and the Duke alike.
They are tested for psychic sensitivity before every deployment. Nobody asks about the ones who fail.]]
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

CLASS.weapon_knowledge = 3
CLASS.min_weapon_knowledge = 1
CLASS.max_weapon_knowledge = 6
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 3

CLASS_GESTALT_KITEZH_MARINE = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
