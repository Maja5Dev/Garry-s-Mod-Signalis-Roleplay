CLASS.name = "ALF Tunneler ARAR"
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
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 75),
		skin = "0",
		gender = gender
	}, groups, hairs)
end

-- 0 is Body, 2 is Headgear, 3 is Mask and 4 is Armor, the ones after 9 depend on the model
AddOutfit("female", "alf_tunneler", {}, 2) -- assault helmet and a jacket
AddOutfit("female", "alf_tunneler", {[2] = 1}, 2) -- jacket and headphones
AddOutfit("female", "alf_tunneler", {[2] = 2, [10] = 1, [11] = 1}, 2) -- cap

CLASS.health = 120
CLASS.physical_damage_taken = 0.7
CLASS.bullet_damage_taken = 0.7
CLASS.mental_strength = 0.92
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 0.9
CLASS.ladder_speed = 1.15
CLASS.jump_power = 0.9
CLASS.max_stamina = 1.87
CLASS.add_max_weight = 7
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.description = {
	[[Anarchist Liberation Front
- Tunneler ARAR -
Type: ARAR maintenance unit]],

	[[ARAR units who kept the tunnels of Rotfront running for the Nation and now do it for themselves.
Whole streets of the Front only have air and light because of them.]]
}

CLASS.talkPitch = 98
CLASS.talkSpeed = 0.8
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_arar.wav",
		volume = 1,
		sndLevel = 105,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 62,
	pitch = 96
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 1
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 4
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 3

CLASS_REPLIKA_ARAR_ALF = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
end
