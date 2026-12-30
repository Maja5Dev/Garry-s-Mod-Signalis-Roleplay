CLASS.name = "Ivory Court Guard"
CLASS.faction = FACTION_COURT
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
AddOutfit("female", "duke_guard_f", {}, 1) -- armor
AddOutfit("female", "duke_guard_f", {[4] = 1}, 1) -- uniform
AddOutfit("female", "duke_guard_f", {[4] = 1, [10] = 1}, 1) -- uniform and a halo
AddOutfit("male", "duke_guard_m", {}, 1) -- peaked cap and armor
AddOutfit("male", "duke_guard_m", {[2] = 1, [4] = 1}, 1) -- uniform
AddOutfit("male", "duke_guard_m", {[2] = 2}, 1) -- helmet and armor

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
	[[Ivory Court
- Guard -
Type: Gestalt household guard]],

	[[The guard of the Grand Duke. Their uniforms are kept spotless, because the Court has to look like the Empire that everyone else let go of.]]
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

CLASS_GESTALT_COURT_GUARD = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
