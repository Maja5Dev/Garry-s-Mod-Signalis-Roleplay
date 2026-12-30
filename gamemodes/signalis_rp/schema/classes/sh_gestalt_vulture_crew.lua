CLASS.name = "Ash-Vulture Crew"
CLASS.faction = FACTION_VULTURE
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
AddOutfit("male", "vult_crew", {}, 1) -- salvage suit

CLASS.health = 100
CLASS.physical_damage_taken = 0.95
CLASS.bullet_damage_taken = 0.95
CLASS.mental_strength = 1
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1
CLASS.ladder_speed = 1.2
CLASS.jump_power = 1
CLASS.max_stamina = 1.4

CLASS.description = {
	[[Ash-Vultures
- Crew -
Type: Gestalt salvager]],

	[[Expendable crews of the fleet citadels. They cut wrecks apart in corrupted zones, for a share of whatever they bring back.]]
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

CLASS.weapon_knowledge = 0
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 4
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 4

CLASS_GESTALT_VULTURE_CREW = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
