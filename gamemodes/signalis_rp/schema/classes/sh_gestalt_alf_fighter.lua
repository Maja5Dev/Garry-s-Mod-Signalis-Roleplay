CLASS.name = "ALF Fighter"
CLASS.faction = FACTION_ALF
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
AddOutfit("female", "alf_fighter_f", {}, 3) -- scarf and a vest
AddOutfit("female", "alf_fighter_f", {[4] = 1}, 3) -- work clothes and a scarf
AddOutfit("female", "alf_fighter_f", {[2] = 2, [3] = 1}, 3) -- helmet and a vest
AddOutfit("male", "alf_fighter_m", {}, 3) -- scarf and a vest
AddOutfit("male", "alf_fighter_m", {[3] = 1, [4] = 1}, 3) -- work clothes
AddOutfit("male", "alf_fighter_m", {[2] = 2, [3] = 1}, 3) -- helmet and a vest
AddOutfit("male", "alf_fighter_m", {[3] = 2, [4] = 1}, 3) -- work clothes and a gasmask

CLASS.health = 100
CLASS.physical_damage_taken = 1
CLASS.bullet_damage_taken = 0.9
CLASS.mental_strength = 1.1
CLASS.hunger = 1
CLASS.thirst = 1
CLASS.speed = 1.1
CLASS.ladder_speed = 1.15
CLASS.jump_power = 1.1
CLASS.max_stamina = 1.5

CLASS.description = {
	[[Anarchist Liberation Front
- Fighter -
Type: Gestalt guerilla]],

	[[Miners, workers and deserters from the tunnels of Rotfront. Their gear is stolen, traded or homemade, and they know every tunnel better than the ones who dug it.]]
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
CLASS.max_weapon_knowledge = 5
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 4

CLASS_GESTALT_ALF_FIGHTER = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
