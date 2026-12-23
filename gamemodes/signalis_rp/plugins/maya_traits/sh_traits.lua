--[[
Every trait players can pick when they create a character.

- name, description: shown in character creation and in the "you" tab
- cost: points it takes, negative ones give points back
- excludes: traits it can't be picked with, only one of the two has to list the other
- needs_config: hidden while this config is off, so nobody gets points for a downside that does nothing
- kind: "gestalt" or "replika", only those classes can pick it
- bioresonant: true to only show it to classes that are bioresonant
- canTake: function(class), return false to hide it from a class
- multipliers: {name = number}, 1 changes nothing, several traits multiply together
- bonuses: {name = number}, gets added, several traits add together

Multipliers: hunger and thirst (how fast they drain), stamina (regen, drain gets divided by it), speed, damage (hits,
falls and bullets), fall and bullet (only those, on top of damage), punch, heal_time (injuries), treat_time (using medicine on
someone), virus (chance to catch it), infection (chance for wounds to get infected), footsteps (volume), telepathy (range of
/T and /TBR), think_hearing (range you hear thoughts from), think_leak (range your thoughts get heard from)
Bonuses: carry (in kg), and any attribute ID like medical or weapon

- cough: {min, max}, seconds between coughs
- episodes: {status = name, time = seconds, min = seconds, max = seconds}, gives a health status now and then
- hears_telepathy: hears /TBR nearby without being bioresonant
- leaks_telepathy: everyone nearby hears their /TBR
- telepathy_pain: 1 in this chance to get pain from using telepathy
]]

local HUNGER_CONFIG = "hungerThirstSystemEnabled"
local HEALING_CONFIG = "AdvancedHealingSystemEnabled"

SH_TRAITS = {
-- POSITIVE
	strong = {
		name = "Strong",
		description = "You can carry 5 kg more and punch harder.",
		cost = 5,
		excludes = {"weak"},
		multipliers = {punch = 1.5},
		bonuses = {carry = 5}
	},
	athletic = {
		name = "Athletic",
		description = "You can sprint for longer and catch your breath faster.",
		cost = 5,
		excludes = {"unfit"},
		multipliers = {stamina = 1.3}
	},
	thick_skinned = {
		name = "Thick Skinned",
		description = "Hits, falls and bullets hurt you a bit less.",
		cost = 5,
		excludes = {"thin_skinned"},
		multipliers = {damage = 0.9}
	},
	quick = {
		name = "Quick",
		description = "You move slightly faster.",
		cost = 4,
		excludes = {"slow"},
		multipliers = {speed = 1.05}
	},
	first_aid = {
		name = "First Aid Course",
		description = "You start with one more level of Medical Knowledge.",
		cost = 4,
		canTake = function(class)
			return (class.medical_knowledge or 0) < 6
		end,
		bonuses = {medical = 1}
	},
	weapon_training = {
		name = "Weapon Training",
		description = "You start with one more level of Weapon Knowledge.",
		cost = 4,
		canTake = function(class)
			return (class.weapon_knowledge or 0) < 6
		end,
		bonuses = {weapon = 1}
	},
	fast_healer = {
		name = "Fast Healer",
		description = "Your injuries heal faster on their own.",
		cost = 4,
		excludes = {"slow_healer"},
		needs_config = HEALING_CONFIG,
		multipliers = {heal_time = 0.75}
	},
	low_thirst = {
		name = "Low Thirst",
		description = "You need to drink less often.",
		cost = 3,
		excludes = {"high_thirst"},
		needs_config = HUNGER_CONFIG,
		multipliers = {thirst = 0.75}
	},
	light_eater = {
		name = "Light Eater",
		description = "You need to eat less often.",
		cost = 2,
		excludes = {"hearty_appetite"},
		needs_config = HUNGER_CONFIG,
		multipliers = {hunger = 0.75}
	},
	soft_landing = {
		name = "Soft Landing",
		description = "Falling hurts you a lot less.",
		cost = 2,
		excludes = {"brittle"},
		multipliers = {fall = 0.6}
	},
	resilient = {
		name = "Resilient",
		description = "You are half as likely to catch a virus.",
		cost = 2,
		excludes = {"prone_to_illness"},
		needs_config = HEALING_CONFIG,
		multipliers = {virus = 0.5}
	},
	steady_hands = {
		name = "Steady Hands",
		description = "You treat injuries faster.",
		cost = 2,
		excludes = {"shaky_hands"},
		needs_config = HEALING_CONFIG,
		multipliers = {treat_time = 0.75}
	},
	light_footed = {
		name = "Light Footed",
		description = "Your footsteps are quieter.",
		cost = 2,
		excludes = {"heavy_footed"},
		multipliers = {footsteps = 0.6}
	},

	guarded_mind = {
		name = "Guarded Mind",
		description = "Bioresonant people have to be much closer to hear your thoughts.",
		cost = 1,
		excludes = {"loud_thoughts"},
		multipliers = {think_leak = 0.35}
	},

-- NEGATIVE
	loud_thoughts = {
		name = "Loud Thoughts",
		description = "Bioresonant people hear your thoughts from twice as far.",
		cost = -1,
		multipliers = {think_leak = 2}
	},
	unfit = {
		name = "Unfit",
		description = "You run out of breath sooner and recover slower.",
		cost = -5,
		multipliers = {stamina = 0.75}
	},
	thin_skinned = {
		name = "Thin Skinned",
		description = "Hits, falls and bullets hurt you more.",
		cost = -5,
		multipliers = {damage = 1.15}
	},
	weak = {
		name = "Weak",
		description = "You can carry 5 kg less and your punches are weaker.",
		cost = -4,
		multipliers = {punch = 0.7},
		bonuses = {carry = -5}
	},
	slow = {
		name = "Slow",
		description = "You move slightly slower.",
		cost = -4,
		multipliers = {speed = 0.93}
	},
	slow_healer = {
		name = "Slow Healer",
		description = "Your injuries take longer to heal on their own.",
		cost = -3,
		needs_config = HEALING_CONFIG,
		multipliers = {heal_time = 1.4}
	},
	high_thirst = {
		name = "High Thirst",
		description = "You need to drink more often.",
		cost = -3,
		needs_config = HUNGER_CONFIG,
		multipliers = {thirst = 1.35}
	},
	hearty_appetite = {
		name = "Hearty Appetite",
		description = "You need to eat more often.",
		cost = -2,
		needs_config = HUNGER_CONFIG,
		multipliers = {hunger = 1.35}
	},
	brittle = {
		name = "Brittle",
		description = "Falling hurts you a lot more.",
		cost = -2,
		multipliers = {fall = 1.5}
	},
	prone_to_illness = {
		name = "Prone to Illness",
		description = "You are twice as likely to catch a virus.",
		cost = -2,
		needs_config = HEALING_CONFIG,
		multipliers = {virus = 2}
	},
	shaky_hands = {
		name = "Shaky Hands",
		description = "You take longer to treat injuries.",
		cost = -1,
		needs_config = HEALING_CONFIG,
		multipliers = {treat_time = 1.4}
	},
	heavy_footed = {
		name = "Heavy Footed",
		description = "Your footsteps are louder.",
		cost = -1,
		multipliers = {footsteps = 1.5}
	},

-- GESTALT
	medical_school = {
		name = "Medical School",
		description = "You start with two more levels of Medical Knowledge.",
		kind = "gestalt",
		cost = 7,
		excludes = {"first_aid"},
		bonuses = {medical = 2}
	},
	military_service = {
		name = "Military Service",
		description = "You start with two more levels of Weapon Knowledge.",
		kind = "gestalt",
		cost = 7,
		excludes = {"weapon_training"},
		bonuses = {weapon = 2}
	},
	sensitive = {
		name = "Sensitive",
		description = "You faintly sense bioresonance. You hear what bioresonant people nearby tell each other, but can't answer.",
		kind = "gestalt",
		cost = 4,
		canTake = function(class)
			return !class.isBioresonant
		end,
		hears_telepathy = true
	},
	strong_immunity = {
		name = "Strong Immune System",
		description = "Your wounds get infected a lot less often.",
		kind = "gestalt",
		cost = 3,
		excludes = {"weak_immunity"},
		needs_config = HEALING_CONFIG,
		multipliers = {infection = 0.4}
	},
	old_injury = {
		name = "Old Injury",
		description = "A leg that never healed right. You move slightly slower and falls hurt more.",
		kind = "gestalt",
		cost = -4,
		multipliers = {speed = 0.95, fall = 1.3}
	},
	smokers_cough = {
		name = "Smoker's Cough",
		description = "You cough every few minutes and get out of breath a bit sooner.",
		kind = "gestalt",
		cost = -3,
		needs_config = HEALING_CONFIG,
		multipliers = {stamina = 0.9},
		cough = {120, 360}
	},
	weak_immunity = {
		name = "Weak Immune System",
		description = "Your wounds get infected twice as often.",
		kind = "gestalt",
		cost = -2,
		needs_config = HEALING_CONFIG,
		multipliers = {infection = 2}
	},
	melancholic = {
		name = "Melancholic",
		description = "Sadness comes over you now and then.",
		kind = "gestalt",
		cost = -1,
		needs_config = HEALING_CONFIG,
		episodes = {status = "sadness", time = 600, min = 1800, max = 3600}
	},

-- REPLIKA
	reinforced_shell = {
		name = "Reinforced Shell",
		description = "Extra plating. Bullets hurt you less.",
		kind = "replika",
		cost = 4,
		excludes = {"cracked_shell", "light_frame"},
		multipliers = {bullet = 0.85}
	},
	cargo_frame = {
		name = "Cargo Frame",
		description = "Built for hauling. You can carry 8 kg more, but move slightly slower.",
		kind = "replika",
		cost = 3,
		excludes = {"light_frame"},
		multipliers = {speed = 0.96},
		bonuses = {carry = 8}
	},
	light_frame = {
		name = "Lightweight Frame",
		description = "You move faster, but can carry 3 kg less and falls hurt more.",
		kind = "replika",
		cost = 3,
		multipliers = {speed = 1.07, fall = 1.2},
		bonuses = {carry = -3}
	},
	efficient_metabolism = {
		name = "Efficient Metabolism",
		description = "Your body wastes little. You need to eat and drink a bit less often.",
		kind = "replika",
		cost = 3,
		excludes = {"inefficient_metabolism"},
		needs_config = HUNGER_CONFIG,
		multipliers = {hunger = 0.85, thirst = 0.85}
	},
	unstable_persona = {
		name = "Unstable Persona",
		description = "Your persona slips now and then, and you can't trust what you see and hear for a few minutes.",
		kind = "replika",
		cost = -5,
		needs_config = HEALING_CONFIG,
		episodes = {status = "psychosis", time = 180, min = 1800, max = 3600}
	},
	cracked_shell = {
		name = "Cracked Shell",
		description = "Damage that was never repaired properly. Bullets hurt you more.",
		kind = "replika",
		cost = -4,
		multipliers = {bullet = 1.2}
	},
	worn_joints = {
		name = "Worn Joints",
		description = "Many years of service. You tire a bit sooner and your steps are louder.",
		kind = "replika",
		cost = -3,
		multipliers = {stamina = 0.9, footsteps = 1.3}
	},
	inefficient_metabolism = {
		name = "Inefficient Metabolism",
		description = "You need to eat and drink a bit more often.",
		kind = "replika",
		cost = -3,
		needs_config = HUNGER_CONFIG,
		multipliers = {hunger = 1.2, thirst = 1.2}
	},

-- BIORESONANT
	strong_signal = {
		name = "Strong Signal",
		description = "Your telepathy reaches 50% further.",
		bioresonant = true,
		cost = 3,
		excludes = {"weak_signal"},
		multipliers = {telepathy = 1.5}
	},
	mind_reader = {
		name = "Mind Reader",
		description = "You hear the thoughts of others from 50% further away.",
		bioresonant = true,
		cost = 3,
		multipliers = {think_hearing = 1.5}
	},
	resonance_headaches = {
		name = "Resonance Headaches",
		description = "Using telepathy sometimes hurts.",
		bioresonant = true,
		cost = -3,
		needs_config = HEALING_CONFIG,
		telepathy_pain = 4
	},
	weak_signal = {
		name = "Weak Signal",
		description = "Your telepathy only reaches half as far.",
		bioresonant = true,
		cost = -3,
		multipliers = {telepathy = 0.5}
	},
	leaking_signal = {
		name = "Leaking Signal",
		description = "Everyone nearby hears what you say to other bioresonant people with /TBR.",
		bioresonant = true,
		cost = -2,
		leaks_telepathy = true
	}
}
