CLASS.name = "ALF Severed KLBR"
CLASS.faction = FACTION_ALF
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
		hullMaxs = Vector(10, 10, 60),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

-- 0 is Body, 2 is Headgear, 3 is Mask and 4 is Armor, the ones after 9 depend on the model
AddOutfit("female", "alf_klbr", {}, 1) -- vest
AddOutfit("female", "alf_klbr", {[2] = 1, [4] = 1}, 1) -- side cap

CLASS.health = 115
CLASS.physical_damage_taken = 0.9
CLASS.bullet_damage_taken = 0.75
CLASS.mental_strength = 0.8
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1.1
CLASS.ladder_speed = 1.35
CLASS.jump_power = 0.87
CLASS.max_stamina = 2.15
CLASS.add_max_weight = 3
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[Anarchist Liberation Front
- Severed KLBR -
Type: KLBR unit without bioresonance]],

	[[A KLBR stripped of her bioresonance completely, the only way the Front would take her in.
It is quiet in her head now. Not all of them wanted that.]]
}

CLASS.talkPitch = 106
CLASS.talkSpeed = 0.88
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_klbr.wav",
		volume = 1,
		sndLevel = 105,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 62,
	pitch = 105
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 0
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 3
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 4

CLASS_REPLIKA_KLBR_ALF = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	ix.class.GiveArmor(character, "armor_klbr")
end
