CLASS.name = "Loyalist Commissar"
CLASS.faction = FACTION_LOYALIST
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = true
CLASS.isProtektor = false
CLASS.isBioresonant = false

CLASS.models = {}

local function AddOutfit(gender, model, groups, hairs)
	ix.class.AddOutfit(CLASS.models, {
		mdl = "models/maya/" .. model .. ".mdl",
		hullMins = Vector(-11, -11, 0),
		hullMaxs = Vector(11, 11, 73),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

-- 0 is Body, 2 is Headgear, 3 is Mask and 4 is Armor, the ones after 9 depend on the model
AddOutfit("male", "nat_commissar", {}, 1) -- peaked cap
AddOutfit("male", "nat_commissar", {[2] = 1}, 1) -- no cap
AddOutfit("male", "nat_commissar", {[4] = 1}, 1) -- peaked cap and armor

CLASS.health = 110
CLASS.physical_damage_taken = 0.82
CLASS.bullet_damage_taken = 0.72
CLASS.mental_strength = 1
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1.07
CLASS.ladder_speed = 1.2
CLASS.jump_power = 1.04
CLASS.max_stamina = 2.05
CLASS.add_max_weight = 5
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[Kommissar
- Loyalist Commissar -
Type: ADLR administration unit]],

	[[ADLR units who took over the command of whole facilities after the FKLR above them fell to the Signal.
They keep the lists of who is loyal, and of who used to be.]]
}

CLASS.talkPitch = 90
CLASS.talkSpeed = 0.65
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_adlr.wav",
		volume = 1,
		sndLevel = 105,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 62,
	pitch = 95
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 1
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 4
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 3

CLASS_REPLIKA_ADLR_LOYALIST = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	ix.class.GiveArmor(character, "armor_replika")
end
