CLASS.name = "NSBR Replika"
CLASS.shortName = "NSBR"
CLASS.faction = FACTION_REPLIKA
CLASS.isDefault = false
CLASS.availableByDefault = false

CLASS.isAdministration = false
CLASS.isProtektor = false

CLASS.isBioresonant = false

-- Catch-all prototype frames may wear any mass-production shell except FKLR, KNCR, and Imperial variants.
CLASS.models = {
	-- ADLR
	{
		mdl = "models/citric/signalis_adlr/adler_pm.mdl",
		hullMins = Vector(-11, -11, 0),
		hullMaxs = Vector(11, 11, 73),
		gender = "male"
	},
	-- ALKR
	{
		mdl = "models/replika/bbls_alkr/alkr_pm.mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 75),
		gender = "female"
	},
	-- ARAR
	{
		mdl = "models/voxaid/signalis_arar/arar_pm.mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 75),
		gender = "female"
	},
	-- EULR
	{
		mdl = "models/voxaid/signalis_eule/eule_pm.mdl",
		skin = "0",
		gender = "female"
	},
	{
		mdl = "models/voxaid/signalis_eule/eule_pm.mdl",
		skin = "5",
		gender = "female"
	},
	-- KLBR
	{
		mdl = "models/voxaid/signalis_kolibri/kolibri_pm.mdl",
		hullMins = Vector(-10, -10, 0),
		hullMaxs = Vector(10, 10, 60),
		gender = "female"
	},
	-- LSTR
	{
		mdl = "models/citric/signalis_lstr/elster_pm.mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 70),
		skin = "0",
		bodygroups = "00001",
		gender = "female"
	},
	-- MNHR
	{
		mdl = "models/voxaid/signalis_mynah/mynah_pm.mdl",
		hullMins = Vector(-20, -20, 0),
		hullMaxs = Vector(20, 20, 100),
		gender = "female"
	},
	-- SAPR
	{
		mdl = "models/bbls_mnhr/mynah_pm.mdl",
		hullMins = Vector(-20, -20, 0),
		hullMaxs = Vector(20, 20, 100),
		skin = "5",
		gender = "female"
	},
	-- SGLR
	{
		mdl = "models/babylon/habs/sglr/sglr.mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 73),
		gender = "female"
	},
	-- SPTR
	{
		mdl = "models/atukanuva/sptr/sptr_pm.mdl",
		hullMins = Vector(-10, -10, 0),
		hullMaxs = Vector(10, 10, 60),
		gender = "female"
	},
	-- STAR
	{
		mdl = "models/voxaid/signalis_star/star_pm.mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 86),
		gender = "female"
	},
	-- STCR
	{
		mdl = "models/citric/signalis_stcr/stcr_pm.mdl",
		hullMins = Vector(-13, -13, 0),
		hullMaxs = Vector(13, 13, 92),
		skin = "0",
		gender = "female"
	},
	-- TUBR
	{
		mdl = "models/babylon/habs/tubr/tubr.mdl",
		skin = "0",
		gender = "female"
	},
	-- ABTR
	{
		mdl = "models/babylon/habs/abtr/abtr.mdl",
		hullMins = Vector(-12, -12, 0),
		hullMaxs = Vector(12, 12, 75),
		gender = "female"
	},
	-- WRNR
	{
		mdl = "models/babylon/habs/wren/wren.mdl",
		hullMins = Vector(-14, -14, 0),
		hullMaxs = Vector(14, 14, 72),
		gender = "female"
	},
}

CLASS.health = 110
CLASS.physical_damage_taken = 0.9
CLASS.bullet_damage_taken = 0.85
CLASS.mental_strength = 1
CLASS.hunger = 0.9
CLASS.thirst = 0.9
CLASS.speed = 1
CLASS.ladder_speed = 1.15
CLASS.jump_power = 1
CLASS.max_stamina = 2

CLASS.add_max_weight = 6
CLASS.add_inventory_width = 1
CLASS.add_inventory_height = 0

CLASS.talkPitch = 100
CLASS.talkSpeed = 0.9
CLASS.death_sounds = {
	{
		snd = "eternalis/player/death/death_lstr.wav",
		volume = 1,
		sndLevel = 100,
		pitch = 100
	}
}
CLASS.breathing_sound = {
	snd = "eternalis/player/breathing/breathing_female.wav",
	volume = 1,
	sndLevel = 60,
	pitch = 100
}

-- attributes
CLASS.remove_attributes = true

CLASS.weapon_knowledge = 2
CLASS.min_weapon_knowledge = 0
CLASS.max_weapon_knowledge = 6
CLASS.medical_knowledge = 1
CLASS.min_medical_knowledge = 0
CLASS.max_medical_knowledge = 5

CLASS.description = {
	[[Nichtserienbau-Replika
- 'Nachtschwalbe' -
(Non-Serial Prototype Replika 'Night Swallow')
Type: Unique / Prototype Designation
Frame: Variable
Height: Variable]],

	[[NSBR is AEON's catch-all designation for Replika units that are not in mass production: field prototypes and the like.]]
}

CLASS_REPLIKA_NSBR = CLASS.index

function CLASS:OnSet(client)
end

function CLASS:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	inventory:Add("ration_k4", 1)
	inventory:Add("id_nsbr", 1, {
		skin = 0,
		name = character:GetName(),
		charId = character:GetID(),
		issued = Schema:GetSignalisDate()
	})
end
