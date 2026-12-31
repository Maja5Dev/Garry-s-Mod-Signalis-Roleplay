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
local HAIRS = 65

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

-- more clothes for women
AddOutfit("female", "models/maya/gestalt_mechanic_f.mdl", "0", {}, HAIRS) -- dungarees with tools
AddOutfit("female", "models/maya/gestalt_mechanic_f.mdl", "0", {[10] = 1, [11] = 1}, HAIRS) -- without them

-- sweater, plaid shirt, t-shirt, blouse with a skirt, reflective vest, tracksuit, dress
for body = 0, 6 do
	AddOutfit("female", "models/maya/gestalt_casual_f.mdl", "0", {[0] = body}, HAIRS)
end

-- shirt, turtleneck, scrubs, leather vest, field jacket
for body = 0, 4 do
	AddOutfit("female", "models/maya/gestalt_outdoor_f.mdl", "0", {[0] = body}, HAIRS)
end

-- more clothes for men
-- sweater, plaid shirts in red and blue, t-shirt, reflective vest, tracksuit, tie with suspenders, dungarees, commando sweater
for body = 0, 8 do
	AddOutfit("male", "models/maya/gestalt_casual_m.mdl", "0", {[0] = body}, HAIRS)
end

-- shirt, turtleneck, scrubs, dungarees over a striped shirt
for body = 0, 3 do
	AddOutfit("male", "models/maya/gestalt_outdoor_m.mdl", "0", {[0] = body}, HAIRS)
end

-- coats
for _, gender in ipairs({"female", "male"}) do
	local model = "models/maya/gestalt_outdoor_" .. (gender == "female" and "f" or "m") .. ".mdl"

	AddOutfit(gender, model, "0", {[10] = 1}, HAIRS) -- lab coat over a shirt
	AddOutfit(gender, model, "0", {[0] = 2, [10] = 1, [11] = 1}, HAIRS) -- lab coat and stethoscope over scrubs
	AddOutfit(gender, model, "0", {[0] = 1, [10] = 2}, HAIRS) -- shearling coat
	AddOutfit(gender, model, "0", {[0] = 1, [10] = 3}, HAIRS) -- parka
	AddOutfit(gender, model, "0", {[10] = 4}, HAIRS) -- leather jacket
end

AddOutfit("male", "models/maya/gestalt_doctor_m.mdl", "0", {}, 12) -- doctor

-- characters, only for staff like Isa
local function AddCharacter(gender, name, groups, hairs)
	ix.class.AddOutfit(CLASS.models, {
		mdl = "models/maya/" .. name .. ".mdl",
		hullMins = Vector(-10, -10, 0),
		hullMaxs = Vector(10, 10, 70),
		skin = "0",
		gender = gender,
		canUse = function(ply) return ply:IsStaff() end
	}, groups, hairs)
end

AddCharacter("female", "ariane", {}, 2)
AddCharacter("female", "adele", {}, 1)
AddCharacter("female", "adele", {[10] = 1}, 1) -- trench coat
AddCharacter("female", "facilitator", {}, 1)
AddCharacter("female", "ulrike", {}, 1)
AddCharacter("female", "ilana", {}, 1)
AddCharacter("female", "sandra", {}, 1)
AddCharacter("female", "sandra", {[0] = 1}, 1)
AddCharacter("female", "dilana", {}, 1)
AddCharacter("female", "dilana", {[10] = 1}, 1) -- coat
AddCharacter("female", "ersel", {}, 1)
AddCharacter("female", "helga", {}, 1)
AddCharacter("female", "helga", {[11] = 1}, 1) -- coat
AddCharacter("female", "helga", {[12] = 1}, 1) -- poncho
AddCharacter("female", "minami", {}, 1)
AddCharacter("female", "minami", {[12] = 1}, 1) -- medical gown
AddCharacter("female", "mae", {}, 1)
AddCharacter("female", "odilia", {}, 1)
AddCharacter("female", "odilia", {[10] = 1}, 1) -- coat
AddCharacter("female", "augustina", {}, 1)
AddCharacter("female", "somin", {}, 1)
AddCharacter("female", "somin", {[10] = 1}, 1) -- coat
AddCharacter("female", "wizefa", {}, 1)
AddCharacter("female", "matilda", {}, 3)
AddCharacter("female", "sarita", {}, 3)
AddCharacter("male", "artemiy", {}, 1)
AddCharacter("male", "ocelot", {}, 1)
AddCharacter("male", "sorrow", {}, 1)
AddCharacter("male", "richter", {}, 1)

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
