CLASS.name = "Ivory Court Courtier"
CLASS.faction = FACTION_COURT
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

-- 0 is Body, 2 is Headgear, 3 is Mask and 4 is Armor, the ones after 9 depend on the model
AddOutfit("female", "duke_courtier", {}, 1) -- cloak
AddOutfit("female", "duke_courtier", {[12] = 1}, 1) -- no cloak
AddOutfit("female", "duke_courtier", {[2] = 5}, 1) -- cloak and a beret

CLASS.health = 100
CLASS.physical_damage_taken = 1
CLASS.bullet_damage_taken = 1
CLASS.mental_strength = 1
CLASS.hunger = 1
CLASS.thirst = 1
CLASS.speed = 1
CLASS.ladder_speed = 1
CLASS.jump_power = 1
CLASS.max_stamina = 1

CLASS.description = {
	[[Ivory Court
- Courtier -
Type: Gestalt nobility]],

	[[Nobles, advisors and researchers of the Court. They pay the Choir for silence and study what is left of the song, as politely as such a thing can be done.]]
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
CLASS.max_weapon_knowledge = 2
CLASS.medical_knowledge = 2
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 5

CLASS_GESTALT_COURT_COURTIER = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
