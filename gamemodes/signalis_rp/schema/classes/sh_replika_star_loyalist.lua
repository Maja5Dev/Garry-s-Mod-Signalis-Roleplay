CLASS.name = "Loyalist STAR"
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
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 86),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

-- 0 is Body, 2 is Headgear, 3 is Mask and 4 is Armor, the ones after 9 depend on the model
AddOutfit("female", "nat_star", {}, 1) -- helmet and armor
AddOutfit("female", "nat_star", {[2] = 1, [4] = 1}, 1) -- no helmet or vest
AddOutfit("female", "nat_star", {[2] = 3, [3] = 2}, 1) -- assault helmet and a balaclava

CLASS.health = 120
CLASS.physical_damage_taken = 0.9
CLASS.bullet_damage_taken = 0.75
CLASS.mental_strength = 1.2
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1.05
CLASS.ladder_speed = 1.25
CLASS.jump_power = 1.25
CLASS.max_stamina = 2.07
CLASS.add_max_weight = 8
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[Protektor
- Loyalist STAR -
Type: STAR security unit]],

	[[Protektors who still answer to the Nation. With so few of them left, each one guards what used to be the post of a whole squad.]]
}

CLASS.talkPitch = 95
CLASS.talkSpeed = 0.8
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_star.wav",
		volume = 1,
		sndLevel = 105,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 62,
	pitch = 93
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 4
CLASS.min_weapon_knowledge = 2
CLASS.max_weapon_knowledge = 6
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 3

CLASS_REPLIKA_STAR_LOYALIST = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("baton", 1)
	ix.class.GiveArmor(character, "armor_star")
end
