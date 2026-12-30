CLASS.name = "Choir Thrall"
CLASS.faction = FACTION_CHOIR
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
AddOutfit("male", "choir_thrall", {}, 1) -- golden mask
AddOutfit("male", "choir_thrall", {[2] = 2, [3] = 1}, 1) -- helmet
AddOutfit("male", "choir_thrall", {[3] = 3, [4] = 1}, 1) -- balaclava without armor

CLASS.health = 120
CLASS.physical_damage_taken = 0.8
CLASS.bullet_damage_taken = 0.75
CLASS.mental_strength = 0.7
CLASS.hunger = 0.7
CLASS.thirst = 0.7
CLASS.speed = 0.95
CLASS.ladder_speed = 0.9
CLASS.jump_power = 0.95
CLASS.max_stamina = 1.6

CLASS.description = {
	[[Harmonic Choir
- Thrall -
Type: Gestalt soldier of a hivemind]],

	[[Captured soldiers of the old Empire, joined into one mind by the Signal. They do not tire, do not argue, and rarely remember their names.]]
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
CLASS.max_weapon_knowledge = 5
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 1

CLASS_GESTALT_CHOIR_THRALL = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
