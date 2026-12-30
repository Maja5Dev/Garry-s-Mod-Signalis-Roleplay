CLASS.name = "ALKR Replika"
CLASS.shortName = "ALKR"
CLASS.faction = FACTION_REPLIKA
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false

CLASS.isBioresonant = false

CLASS.models = {}

ix.class.AddOutfit(CLASS.models, {
	mdl = "models/maya/alkr.mdl",
	hullMins = Vector(-12, -12, 0),
	hullMaxs = Vector(12, 12, 75),
	gender = "female"
}, {}, 10)

CLASS.health = 120
CLASS.physical_damage_taken = 0.8 -- titanium reinforced shell
CLASS.bullet_damage_taken = 0.8 -- titanium reinforced shell
CLASS.mental_strength = 0.85
CLASS.hunger = 0.9
CLASS.thirst = 0.9
-- titanium shell makes them less mobile
CLASS.speed = 0.9
CLASS.ladder_speed = 1.15
CLASS.jump_power = 0.9 -- not as bad because they are tall
CLASS.max_stamina = 1.87

CLASS.add_max_weight = 7
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.talkPitch = 98
CLASS.talkSpeed = 0.8
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_arar.wav",
		volume = 0.95,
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
	[[Allzweck-Leichte-Kampf-Replika
- 'Alk' -
(Allzweck-Leichte-Kampf-Replika)
Type: Generation 2 Low-Cost General Purpose
Frame: Biomechanical with Titanium-Reinforced Polyethylene Shell
Height: 185 cm]],

	[[ALKR units are the backbone of the Eusan Nation People’s Army. They are mass produced, low cost infantry units most typically found on the frontlines or combat zones during wartime. They are a retrofitted branch of the ARAR unit, given physical upgrades and a persona adjustment. These units are well trained soldiers, loyal to the Nation and its commands.]]
}

CLASS_REPLIKA_ALKR = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("id_alkr", 1, {
		skin = 3,
		name = character:GetName(),
		charId = character:GetID(),
		issued = Schema:GetSignalisDate()
	})
end
