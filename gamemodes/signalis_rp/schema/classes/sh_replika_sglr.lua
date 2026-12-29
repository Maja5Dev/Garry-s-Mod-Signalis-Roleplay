CLASS.name = "SGLR Replika"
CLASS.shortName = "SGLR"
CLASS.faction = FACTION_REPLIKA
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false

CLASS.isBioresonant = true

CLASS.models = {
	{
		mdl = "models/babylon/habs/sglr/sglr.mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 73),
		gender = "female"
	}
}

-- the normal hair, then longer and fluffier step by step
ix.class.AddOutfit(CLASS.models, {
	mdl = "models/rotfront/sglr.mdl",
	hullMins = Vector(-12, -12, 0),
	hullMaxs = Vector(12, 12, 73),
	gender = "female"
}, {}, 5)

CLASS.health = 105
CLASS.physical_damage_taken = 0.9
CLASS.bullet_damage_taken = 0.8
CLASS.mental_strength = 0.9 -- bioresonance overuse and template scars risk destabilization
CLASS.hunger = 0.88
CLASS.thirst = 0.88
CLASS.speed = 1
CLASS.ladder_speed = 1.15
CLASS.jump_power = 1
CLASS.max_stamina = 1.9

CLASS.add_max_weight = 4
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.talkPitch = 104
CLASS.talkSpeed = 0.82
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_klbr.wav",
		volume = 0.9,
		sndLevel = 100,
		pitch = 95
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 58,
	pitch = 102
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 1
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 3
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 2

CLASS.description = {
	[[Signal Gedankenlesen Löschung Replika
- 'Segler' -
(Signal Mind Reading Deletion Replika 'Swift')
Type: Generation 5 Counter-Intelligence Specialist
Frame: Biomechanical with Vocalist Bioresonance Module
Height: 175 cm]],

	[[SGLR units act as the Nation's dedicated Replika for counter-intelligence and communications, handling spycraft, switchboard operations, and long-distance radio work.
Their bioresonant capabilities are that of a Vocalist — they can harmonize with a target's song nearly undetectably to gather information, then isolate that person's song to prevent them from calling for aid.
Production ceased in the year 76; no new units have been made in two rotations.]]
}

CLASS_REPLIKA_SGLR = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("id_sglr", 1, {
		skin = 0,
		name = character:GetName(),
		charId = character:GetID(),
		issued = Schema:GetSignalisDate()
	})
end
