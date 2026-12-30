CLASS.name = "Grand Duke Vane-Kestrel"
CLASS.faction = FACTION_COURT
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
AddOutfit("male", "duke_vanekestrel", {}, 1) -- cloak
AddOutfit("male", "duke_vanekestrel", {[10] = 1}, 1) -- cloak and glasses
AddOutfit("male", "duke_vanekestrel", {[11] = 1}, 1) -- no cloak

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
	[[Ivory Court
- Grand Duke Vane-Kestrel -
Type: Ruler of Vineta]],

	[[The Legitimist Grand Duke, a direct descendant of the Empress. To him the Signal is toxic weather, something to be waited out behind good walls.
He pays the Choir in fuel to be spared from the worst of it, and has not given up on Heimat.]]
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

CLASS_GESTALT_COURT_VANEKESTREL = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
