CLASS.name = "ABTR Replika"
CLASS.shortName = "ABTR"
CLASS.faction = FACTION_REPLIKA
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false

CLASS.isBioresonant = false

CLASS.models = {
	{
		mdl = "models/babylon/habs/abtr/abtr.mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 75),
		gender = "female"
	}
}

-- the normal hair, then longer and fluffier step by step
ix.class.AddOutfit(CLASS.models, {
	mdl = "models/rotfront/abtr.mdl",
	hullMins = Vector(-12, -12, 0),
	hullMaxs = Vector(12, 12, 75),
	gender = "female"
}, {}, 5)

CLASS.health = 115
CLASS.physical_damage_taken = 0.85
CLASS.bullet_damage_taken = 0.85
CLASS.mental_strength = 1 -- calm on duty; fire exposure can trigger panic
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 0.95
CLASS.ladder_speed = 1.1
CLASS.jump_power = 0.92
CLASS.max_stamina = 1.95

CLASS.add_max_weight = 8
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.talkPitch = 100
CLASS.talkSpeed = 0.85
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_lstr.wav",
		volume = 0.95,
		sndLevel = 100,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 60,
	pitch = 98
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 2
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 4
CLASS.medical_knowledge = 0
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 2

CLASS.description = {
	[[Atmosphärische und BodenTaktische Replika
- 'Albatros' -
(Atmosphere and Ground Tactical Replika 'Albatross')
Type: Generation 4 Vehicle Specialist
Frame: Biomechanical with Polyethylene Shell
Height: 178 cm]],

	[[ABTR units serve as the Volksmilitar's vehicle specialists. Designated to specific crafts, Albatrosses are trained to service the Nation's various vehicles in the battlefield — whether as drivers of assault craft, pilots of close air support vehicles, or logistics operators.
While also trained in basic infantry combat, survival skills, and general maintenance, they thrive in their element and rarely like to be torn from it.]]
}

CLASS_REPLIKA_ABTR = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("id_abtr", 1, {
		skin = 0,
		name = character:GetName(),
		charId = character:GetID(),
		issued = Schema:GetSignalisDate()
	})
end
