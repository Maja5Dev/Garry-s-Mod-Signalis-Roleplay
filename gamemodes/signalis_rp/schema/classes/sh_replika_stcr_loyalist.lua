CLASS.name = "Loyalist STCR"
CLASS.faction = FACTION_LOYALIST
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = true
CLASS.isBioresonant = false

CLASS.models = {}

local function AddOutfit(gender, model, groups, hairs)
	ix.class.AddOutfit(CLASS.models, {
		mdl = "models/maya/" .. model .. ".mdl",
		hullMins = Vector(-13, -13, 0),
		hullMaxs = Vector(13, 13, 92),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

-- 0 is Body, 2 is Headgear, 3 is Mask and 4 is Armor, the ones after 9 depend on the model
AddOutfit("female", "nat_stcr", {}, 1) -- assault helmet and a gasmask
AddOutfit("female", "nat_stcr", {[2] = 1, [3] = 1}, 1) -- bareheaded
AddOutfit("female", "nat_stcr", {[2] = 2, [3] = 1}, 1) -- beret

CLASS.health = 130
CLASS.physical_damage_taken = 0.87
CLASS.bullet_damage_taken = 0.72
CLASS.mental_strength = 0.9
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1.04
CLASS.ladder_speed = 1.25
CLASS.jump_power = 1.32
CLASS.max_stamina = 2.05
CLASS.add_max_weight = 9
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[Protektor
- Loyalist STCR -
Type: STCR close combat unit]],

	[[STCR units of the purges on Heimat. They were sent after the bioresonant units first, and after everyone who hid them later.]]
}

CLASS.talkPitch = 90
CLASS.talkSpeed = 0.8
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_stcr.wav",
		volume = 1,
		sndLevel = 105,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 62,
	pitch = 87
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 4
CLASS.min_weapon_knowledge = 2
CLASS.max_weapon_knowledge = 6
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 3

CLASS_REPLIKA_STCR_LOYALIST = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("baton", 1)
	ix.class.GiveArmor(character, "armor_stcr")
end
