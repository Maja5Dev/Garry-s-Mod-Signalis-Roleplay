CLASS.name = "Choir Cultist"
CLASS.faction = FACTION_CHOIR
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
AddOutfit("female", "choir_cultist_f", {}, 7) -- gown and a mantle
AddOutfit("female", "choir_cultist_f", {[12] = 1}, 7) -- gown, mantle and a crown
AddOutfit("female", "choir_cultist_f", {[3] = 2, [14] = 1}, 7) -- gown and a mask
AddOutfit("female", "choir_cultist_f", {[11] = 1}, 7) -- mantle over ordinary clothes
AddOutfit("male", "choir_cultist_m", {}, 3) -- hood
AddOutfit("male", "choir_cultist_m", {[11] = 1}, 3) -- no hood

CLASS.health = 90
CLASS.physical_damage_taken = 1
CLASS.bullet_damage_taken = 1
CLASS.mental_strength = 1.4
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1
CLASS.ladder_speed = 1
CLASS.jump_power = 1
CLASS.max_stamina = 1.1

CLASS.description = {
	[[Harmonic Choir
- Cultist -
Type: Gestalt follower]],

	[[They heard the song and decided to listen. A modified neural dampener keeps their minds in one piece for as long as the Choir has a use for them.]]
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
CLASS.max_weapon_knowledge = 3
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 5

CLASS_GESTALT_CHOIR_CULTIST = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
