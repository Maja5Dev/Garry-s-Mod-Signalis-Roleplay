CLASS.name = "Imperial Officer"
CLASS.faction = FACTION_EMPIRE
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
AddOutfit("female", "imp_officer_f", {}, 65) -- peaked cap
AddOutfit("female", "imp_officer_f", {[2] = 1}, 65) -- no cap
AddOutfit("female", "imp_officer_f", {[2] = 2, [11] = 1}, 65) -- beret and a coat
AddOutfit("male", "imp_officer_m", {}, 65) -- peaked cap
AddOutfit("male", "imp_officer_m", {[2] = 1}, 65) -- no cap
AddOutfit("male", "imp_officer_m", {[0] = 1, [2] = 1}, 65) -- field uniform with a hood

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
	[[Imperial Army
- Officer -
Type: Gestalt command]],

	[[Officers without a front. Some try to hold their garrisons together, others quietly listen to what the warlords have to offer.]]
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
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 4

CLASS_GESTALT_IMPERIAL_OFFICER = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
