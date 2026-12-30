CLASS.name = "Loyalist Guard"
CLASS.faction = FACTION_LOYALIST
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
AddOutfit("female", "nat_guard_f", {}, 1) -- helmet, armor and a coat
AddOutfit("female", "nat_guard_f", {[2] = 2, [4] = 1}, 1) -- coat and a side cap
AddOutfit("female", "nat_guard_f", {[0] = 1, [2] = 3, [3] = 1, [10] = 1}, 1) -- field uniform, assault helmet and a gasmask
AddOutfit("male", "nat_guard_m", {}, 1) -- helmet and heavy armor
AddOutfit("male", "nat_guard_m", {[2] = 2, [4] = 1}, 1) -- uniform and a side cap
AddOutfit("male", "nat_guard_m", {[2] = 3, [3] = 1, [4] = 3}, 1) -- assault helmet, gasmask and a heavier vest
AddOutfit("male", "nat_guard_m", {[0] = 1, [2] = 5, [4] = 2}, 1) -- field uniform with a hood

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
	[[Eusan Nation
- Loyalist Guard -
Type: Gestalt infantry]],

	[[Soldiers and volunteers who never stopped following orders, even after there was nobody left to give them.
They hold the underground facilities of Heimat and the checkpoints of the quarantine on Leng.]]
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
CLASS.max_medical_knowledge = 3

CLASS_GESTALT_LOYALIST_GUARD = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
