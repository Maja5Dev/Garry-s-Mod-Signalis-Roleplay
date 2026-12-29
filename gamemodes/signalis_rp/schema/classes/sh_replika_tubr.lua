CLASS.name = "TUBR Replika"
CLASS.shortName = "TUBR"
CLASS.faction = FACTION_REPLIKA
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false
CLASS.isBioresonant = true

CLASS.models = {
	{
		mdl = "models/babylon/habs/tubr/tubr.mdl",
		skin = "0",
		gender = "female"
	}
}

-- the normal hair, then longer and fluffier step by step
ix.class.AddOutfit(CLASS.models, {
	mdl = "models/rotfront/tubr.mdl",
	gender = "female"
}, {}, 5)

CLASS.health = 80
CLASS.physical_damage_taken = 1
CLASS.bullet_damage_taken = 0.80
CLASS.mental_strength = 1
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1
CLASS.ladder_speed = 1.2
CLASS.jump_power = 1
CLASS.max_stamina = 2

CLASS.add_max_weight = 5
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.talkPitch = 110
CLASS.talkSpeed = 0.88
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_eulr.wav",
		volume = 0.95,
		sndLevel = 100,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 60,
	pitch = 105
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 0
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 1
CLASS.medical_knowledge = 3
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 4

CLASS.description = {
	[[Therapie und Unterrichtsbesserungs Replika
- 'Taube' -
Type: Generation 5 Therapy Replikas
Frame: Biomechanical with Polyethylene Shell
Height: 175 cm]],

	[[TUBR units are designated therapists for Replikas in need of emotional stabilization.
These curly-haired Replikas are often assigned to a Storch in-order to help them process their temperament.
Taubes are social and play a diplomatic role amongst Replikas, per their namesake 'Dove'.
Unfit for combat, with no weapon knowledge whatsoever, these Replikas are pacifist by design.
Under no circumstance should a TUBR meet another TUBR.]]
}


CLASS_REPLIKA_TUBR = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("id_tubr", 1, {
		skin = 0,
		name = character:GetName(),
		charId = character:GetID(),
		issued = Schema:GetSignalisDate()
	})
end
