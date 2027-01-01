CLASS.name = "ORLR Replika"
CLASS.shortName = "ORLR"
CLASS.faction = FACTION_REPLIKA
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false

CLASS.isBioresonant = false

CLASS.models = {}

local function AddOutfit(groups)
	ix.class.AddOutfit(CLASS.models, {
		mdl = "models/maya/orlr.mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 73),
		skin = "0",
		gender = "female"
	}, groups, 16)
end

-- 2 is the headset, 4 is Armor, 5 is Gear, then the backpack, the radio on the chest and the shoulder pads
AddOutfit({[2] = 1, [4] = 1, [5] = 1, [10] = 1, [11] = 1, [12] = 1})
AddOutfit({[2] = 1, [5] = 1, [10] = 1})
AddOutfit({[5] = 1})

CLASS.health = 115
CLASS.physical_damage_taken = 0.75
CLASS.bullet_damage_taken = 0.72
CLASS.mental_strength = 1.2
CLASS.hunger = 0.8
CLASS.thirst = 0.8
CLASS.speed = 1
CLASS.ladder_speed = 1.2
CLASS.jump_power = 1.05
CLASS.max_stamina = 2
CLASS.add_max_weight = 10
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.talkPitch = 101
CLASS.talkSpeed = 0.85
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_lstr.wav",
		volume = 1,
		sndLevel = 105,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 62,
	pitch = 99
}

CLASS.description = {
	[[ORLR Replika
- 'Oriole' -
Type: Field equipment and signals technician
Frame: Biomechanical with Polyethylene Shell and detachable armor plating
Height: 180 cm]],

	[[ORLR units carry their workshop with them: a headset for looking into machinery and dark places, a radio on the chest, and a backpack with a gas canister and tools.
They are sent where a repair crew wouldn't last long, which is why they were given plates of their own.]]
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 2
CLASS.min_weapon_knowledge = 1
CLASS.max_weapon_knowledge = 5
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 4

CLASS_REPLIKA_ORLR = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("id_orlr", 1, {
		skin = 0,
		name = character:GetName(),
		charId = character:GetID(),
		issued = Schema:GetSignalisDate()
	})
	ix.class.GiveArmor(character, "armor_replika")
end
