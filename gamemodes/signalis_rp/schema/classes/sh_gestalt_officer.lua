CLASS.name = "Gestalt Officer"
CLASS.faction = FACTION_GESTALT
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

-- 0 is Body, 2 is Headgear and 4 is Armor
AddOutfit("female", "gestalt_officer_f", {[2] = 1}, 65) -- peaked cap
AddOutfit("female", "gestalt_officer_f", {}, 65) -- no cap
AddOutfit("male", "gestalt_officer_m", {[2] = 1}, 65) -- peaked cap
AddOutfit("male", "gestalt_officer_m", {}, 65) -- no cap
AddOutfit("male", "gestalt_officer_m", {[0] = 1}, 65) -- other uniform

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
	[[Eusan Nation
- Officer -
Type: Gestalt command]]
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

CLASS_GESTALT_OFFICER = CLASS.index

function CLASS:OnSet(client)
end
