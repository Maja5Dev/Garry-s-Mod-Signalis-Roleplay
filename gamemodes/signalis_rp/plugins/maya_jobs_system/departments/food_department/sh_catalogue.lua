local PLUGIN = PLUGIN

-- What can be delivered, stored, grown and sold. Everything here is an item ID.

-- Where things have to be kept. Everything that isn't listed is dry and can be kept anywhere.
PLUGIN.itemKinds = {
	steak_raw = "frozen",
	tritip_raw = "frozen",
	bacon_raw = "frozen",
	bacon_raw_big = "frozen",
	fish_bass_raw = "frozen",
	chicken_leg_raw = "frozen",

	bratwurst = "chilled",
	cheese = "chilled",
	tomato = "chilled",
	lettuce = "chilled",
	cabbage = "chilled",
	carrot = "chilled",
	bellpepper = "chilled",
	corn = "chilled",
	melon = "chilled",
	orange = "chilled",
	apple = "chilled",
	banana = "chilled",
	cucumber = "chilled",
	garlic = "chilled",
	onion = "chilled",
	pumpkin = "chilled",
	butter = "chilled",
	milk = "chilled",
	egg_raw = "chilled",
	salami = "chilled",
	strawberry = "chilled",
	forest_berries = "chilled",
	lemon = "chilled"
}

function PLUGIN:GetItemKind(uniqueID)
	return self.itemKinds[uniqueID] or "dry"
end

-- The rations that can be made and sold
PLUGIN.rations = {
	ration_c = true,
	ration_s = true,
	ration_f99 = true,
	ration_k4 = true
}

-- Things for the department itself, which can be taken straight out of any storage
PLUGIN.supplies = {plant_nutrients = true}

-- What can be ordered: one crate for every line. The food is mixed on purpose, so it has to be sorted.
PLUGIN.pallets = {
	groceries = {variant = "food", crates = {
		{"tomato", 10}, {"lettuce", 8}, {"onion", 8}, {"cheese", 3}, {"bread", 5}, {"baked_potato", 6}
	}},
	vegetables = {variant = "food", crates = {
		{"potato", 12}, {"carrot", 12}, {"cabbage", 5}, {"cucumber", 8}, {"onion", 8}, {"garlic", 8}
	}},
	meat = {variant = "food", crates = {
		{"steak_raw", 8}, {"tritip_raw", 5}, {"bacon_raw", 10}, {"fish_bass_raw", 4}, {"bratwurst", 8},
		{"ration_meat_tin", 6}
	}},
	bakery = {variant = "food", crates = {
		{"bread", 6}, {"breadlong", 6}, {"cheese", 3}, {"muffin", 8}, {"orange", 10}, {"apple", 10}
	}},
	drinks = {variant = "food", crates = {
		{"water", 10}, {"water", 10}, {"apple_juice", 8}, {"tea", 8}, {"coffee_black", 8}, {"beer_can", 6}
	}},
	preserves = {crates = {
		{"canned_meat", 8}, {"sardines", 8}, {"crackers", 10}, {"mre", 4}, {"ration_l89", 6}, {"ration_rfn", 6}
	}},
	cooking = {crates = {
		{"flour", 8}, {"milk", 10}, {"rice", 8}, {"pasta_box", 8}, {"cooking_oil", 6}, {"coffee_beans", 4}
	}},
	rations = {variant = "food", crates = {
		{"ration_c", 6}, {"ration_s", 6}, {"ration_f99", 6}, {"ration_k4", 6}, {"ration_beef_tin", 6},
		{"ration_knaeckebrot", 8}
	}},

	-- These can't be grown, so they're for both kinds of facility
	baking = {crates = {
		{"flour", 10}, {"sugar", 8}, {"salt", 6}, {"butter", 8}, {"milk", 10}, {"egg_raw", 10}
	}},
	fresh = {crates = {
		{"potato", 10}, {"chicken_leg_raw", 8}, {"salami", 6}, {"strawberry", 8}, {"forest_berries", 8}, {"lemon", 8}
	}},
	pantry = {crates = {
		{"coffee", 4}, {"tea_leaves_black", 6}, {"tea_leaves_green", 6}, {"tea_leaves_chamomile", 6}, {"cocoa", 6}, {"vinegar", 4}
	}},

	field_seeds = {variant = "hydroponics", crates = {
		{"seed_packet_pumpkin", 3}, {"seed_packet_wheat", 3}, {"seed_packet_potato", 3}, {"plant_nutrients", 4}
	}},
	vegetable_seeds = {variant = "hydroponics", crates = {
		{"seed_packet_tomato", 3}, {"seed_packet_cabbage", 3}, {"seed_packet_cucumber", 3}, {"seed_packet_onion", 2},
		{"seed_packet_garlic", 2}, {"seed_packet_potato", 2}, {"plant_nutrients", 4}
	}},
	fruit_seeds = {variant = "hydroponics", crates = {
		{"seed_packet_apple", 3}, {"seed_packet_banana", 3}, {"seed_packet_melon", 3}, {"seed_packet_orange", 3},
		{"plant_nutrients", 4}
	}},
	nutrients = {variant = "hydroponics", crates = {
		{"plant_nutrients", 8}, {"plant_nutrients", 8}, {"plant_nutrients", 8}
	}}
}

-- By the seeds they grow from. Time is compared to the grow time in the config.
PLUGIN.crops = {
	seed_packet_tomato = {item = "tomato", amount = 16, time = 0.8},
	seed_packet_cucumber = {item = "cucumber", amount = 16, time = 0.8},
	seed_packet_cabbage = {item = "cabbage", amount = 8, time = 0.8},
	seed_packet_onion = {item = "onion", amount = 20, time = 0.7},
	seed_packet_garlic = {item = "garlic", amount = 20, time = 0.7},
	seed_packet_potato = {item = "potato", amount = 20, time = 0.8},
	seed_packet_melon = {item = "melon", amount = 6, time = 1},
	seed_packet_orange = {item = "orange", amount = 14, time = 1.2},
	seed_packet_apple = {item = "apple", amount = 14, time = 1.2},
	seed_packet_banana = {item = "banana", amount = 14, time = 1.2},
	seed_packet_pumpkin = {item = "pumpkin", amount = 6, time = 1},
	seed_packet_wheat = {item = "wheat", amount = 18, time = 0.7}
}

for seed in pairs(PLUGIN.crops) do
	PLUGIN.supplies[seed] = true
end
