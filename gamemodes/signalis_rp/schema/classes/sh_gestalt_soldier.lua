CLASS.name = "Gestalt Soldier"
CLASS.faction = FACTION_GESTALT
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

-- 2 is Headgear, 4 is Armor and 5 is Gear, the ones that don't have a choice here wear their own gear
AddOutfit("male", "soldier", {}, 65) -- uniform
AddOutfit("male", "soldier", {[2] = 1, [4] = 1, [5] = 1}, 65) -- hat, armor and gear
AddOutfit("male", "gestalt_soldier_m", {}, 1) -- helmet, balaclava and a vest
AddOutfit("male", "gestalt_veteran_m", {}, 12) -- beret and a vest
AddOutfit("female", "gestalt_trooper_f", {}, 12) -- headset, vest and a backpack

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
- Soldier -
Type: Gestalt infantry]]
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

CLASS_GESTALT_SOLDIER = CLASS.index

function CLASS:OnSet(client)
end
