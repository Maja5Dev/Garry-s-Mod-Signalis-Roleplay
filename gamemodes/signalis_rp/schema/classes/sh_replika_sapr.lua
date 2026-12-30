CLASS.name = "SAPR Replika"
CLASS.shortName = "SAPR"
CLASS.faction = FACTION_REPLIKA
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false

CLASS.isBioresonant = false

CLASS.models = {}

-- there is no SAPR in the Maya models, the MNHR has the same frame
ix.class.AddOutfit(CLASS.models, {
	mdl = "models/maya/mnhr.mdl",
	hullMins = Vector(-20, -20, 0),
	hullMaxs = Vector(20, 20, 100),
	gender = "female"
}, {}, 1)

CLASS.health = 220
CLASS.physical_damage_taken = 1
CLASS.bullet_damage_taken = 1
CLASS.mental_strength = 0.65
CLASS.hunger = 0.9
CLASS.thirst = 0.9

CLASS.speed = 0.6
CLASS.ladder_speed = 1.02
CLASS.jump_power = 0.8
CLASS.max_stamina = 1.87

CLASS.add_max_weight = 10
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.talkPitch = 68
CLASS.talkSpeed = 0.6
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_mnhr.wav",
		volume = 0.90,
		sndLevel = 100,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 60,
	pitch = 95
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 1
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 3
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 3

CLASS.description = {
	[[Schwere Anti-Panzer Replika 
- 'Schnapper' -
(Schwere Anti-Panzer Replika)
Type: Generation 3 Heavy Combatant
Frame: High-Security Reinforced Armor-Plated Servoshell Frame
Height: 260 cm]],

	[[SAPR units, much like the MNHR, is a Generation-3 heavy duty unit encased in a High-Security Reinforced Armor-Plated Servoshell Frame with a key difference of an altered persona. Just like the ALKR units, SAPR units can be either retrofitted from a MNHR unit, or built in a factory, manufactured with their combat personas already installed. These walking tanks are capable of taking some serious damage before expiring on the battlefield.]]
}

CLASS_REPLIKA_SAPR = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("id_sapr", 1, {
		skin = 10,
		name = character:GetName(),
		charId = character:GetID(),
		issued = Schema:GetSignalisDate()
	})
end
