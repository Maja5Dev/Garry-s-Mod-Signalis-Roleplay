CLASS.name = "Margravine Solis"
CLASS.faction = FACTION_VULTURE
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = true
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
AddOutfit("female", "vult_solis", {}, 1) -- coat and a poncho
AddOutfit("female", "vult_solis", {[13] = 1}, 1) -- coat, poncho and glasses
AddOutfit("female", "vult_solis", {[11] = 1, [12] = 1}, 1) -- suit

CLASS.health = 110
CLASS.physical_damage_taken = 0.9
CLASS.bullet_damage_taken = 0.8
CLASS.mental_strength = 1.4
CLASS.hunger = 1
CLASS.thirst = 1
CLASS.speed = 1
CLASS.ladder_speed = 1
CLASS.jump_power = 1
CLASS.max_stamina = 1.2

CLASS.description = {
	[[Ash-Vultures
- Margravine Solis -
Type: Owner of the fleet]],

	[[Once the logistics minister of the Empire, now the arms dealer of everyone who fights over what is left of it.
The Signal is neither holy nor evil to her. It has a price, like anything else.]]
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

CLASS.weapon_knowledge = 1
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 4
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 4

CLASS_GESTALT_VULTURE_SOLIS = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
