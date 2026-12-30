CLASS.name = "Gestalt"
CLASS.faction = FACTION_GESTALT
CLASS.isDefault = true
CLASS.models = {}

-- Isa
ix.class.AddOutfit(CLASS.models, {
	mdl = "models/maya/isa.mdl",
	hullMins = Vector(-10, -10, 0),
	hullMaxs = Vector(10, 10, 70),
	gender = "female",
	canUse = function(ply) return ply:IsStaff() end
}, {}, 2)

-- the generic models all have the same hairstyles, collected from every other model
local HAIRS = 57

local function AddOutfit(gender, model, skin, groups, hairs)
	ix.class.AddOutfit(CLASS.models, {
		mdl = model,
		hullMins = Vector(-10, -10, 0),
		hullMaxs = Vector(10, 10, 70),
		skin = skin,
		gender = gender
	}, groups, hairs)
end

-- women
-- cardigans in red, green, blue and ochre
for body = 0, 3 do
	AddOutfit("female", "models/maya/gestalt_civilian_f.mdl", "0", {[0] = body}, HAIRS)
end

AddOutfit("female", "models/maya/gestalt_civilian_f.mdl", "0", {[4] = 2}, HAIRS) -- poncho
AddOutfit("female", "models/maya/gestalt_civilian_f.mdl", "0", {[11] = 1}, HAIRS) -- medical gown

-- work clothes in orange, olive, red and teal
for body = 0, 3 do
	AddOutfit("female", "models/maya/gestalt_worker_f.mdl", "0", {[0] = body}, HAIRS)
end

AddOutfit("female", "models/maya/gestalt_f.mdl", "0", {}, HAIRS) -- black uniform
AddOutfit("female", "models/maya/gestalt_f.mdl", "0", {[10] = 1}, HAIRS) -- with a medical coat

-- men
-- suits in ochre, gray, blue and olive, then the same with a long coat
for body = 0, 7 do
	AddOutfit("male", "models/maya/gestalt_civilian_m.mdl", "0", {[0] = body}, HAIRS)
end

-- work clothes in orange, olive, red and teal
for body = 0, 3 do
	AddOutfit("male", "models/maya/gestalt_worker_m.mdl", "0", {[0] = body}, HAIRS)
end

AddOutfit("male", "models/maya/gestalt_m.mdl", "0", {}, HAIRS) -- black uniform

CLASS.health = 75 -- amount of health the player has
CLASS.physical_damage_taken = 1 --  multiplier of how much damage the player receives from fall damage, prop damage, physical/melee attacks
CLASS.bullet_damage_taken = 1 --  multiplier of how much damage the player receives from bullet damage
CLASS.mental_strength = 1 -- multiplier of how strong the character is mentally, will affect persona degradation and trauma, how fast they heal
CLASS.hunger = 1 -- multiplier of how fast the hunger of the player will increase
CLASS.thirst = 1 -- multiplier of how fast the thirst of the player will increase
CLASS.speed = 1 -- multiplier of how fast the player can run
CLASS.ladder_speed = 1 -- multiplier of how fast the player can climb ladders
CLASS.jump_power = 1 -- multiplier of how strong the player can jump
CLASS.max_stamina = 1 -- multiplier of how much stamina the player has

CLASS.description = {""}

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
CLASS.max_weapon_knowledge = 0
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 0

CLASS_GESTALT = CLASS.index
