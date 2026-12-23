--[[
Every trait players can pick when they create a character.

- name, description: shown in character creation and in the "you" tab
- cost: points it takes, negative ones give points back
- excludes: traits it can't be picked with, only one of the two has to list the other
- needs_config: hidden while this config is off, so nobody gets points for a downside that does nothing
- canTake: function(class), return false to hide it from a class
- multipliers: {name = number}, 1 changes nothing, several traits multiply together
- bonuses: {name = number}, gets added, several traits add together

Multipliers: hunger and thirst (how fast they drain), stamina (regen, drain gets divided by it), speed, damage (hits,
falls and bullets), fall (only falls, on top of damage), punch, heal_time (injuries), treat_time (using medicine on
someone), virus (chance to catch it), footsteps (volume)
Bonuses: carry (in kg), and any attribute ID like medical or weapon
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

-- NEGATIVE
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
	}
}
