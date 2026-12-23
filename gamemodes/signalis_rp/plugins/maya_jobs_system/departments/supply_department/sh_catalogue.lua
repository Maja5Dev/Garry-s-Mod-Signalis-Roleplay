local PLUGIN = PLUGIN

-- Everything that can be requested and ordered. To add something, add a line to a category: every line is one crate, with
-- the ID that saved orders remember it by, its name, what it costs out of the daily budget and the item IDs in it.
-- Restricted goods can be requested by anyone, but only the Head of Supply can order them.
PLUGIN.categories = {
	{id = "medical", name = "Medical", entries = {
		{id = "first_aid", name = "First Aid Supplies", cost = 120, items = {{"bandage", 10}, {"splint", 4}, {"medkit_small", 2}}},
		{id = "medkits", name = "Medkits", cost = 180, items = {{"medkit_big", 3}, {"medkit_small", 4}}},
		{id = "replika_repair", name = "Replika Repair Supplies", cost = 150, items = {{"repair_patch", 8}, {"repair_spray", 6}, {"repair_spray_big", 2}}},
		{id = "blood", name = "Blood and Oxidant", cost = 140, items = {{"bloodbag", 4}, {"bloodbag_replika", 4}, {"ivbag", 4}}},
		{id = "common_medicine", name = "Common Medicine", cost = 100, items = {{"paracetamol", 3}, {"ibuprofen", 3}, {"aspirin", 3}, {"cough_syrup", 3}, {"amoxicillin", 3}}},
		{id = "psychiatric_medicine", name = "Psychiatric Medicine", cost = 110, items = {{"alprazolam", 3}, {"haloperidol", 3}, {"levetiracetam", 3}, {"sedative", 2}}},
		{id = "strong_medicine", name = "Painkillers and Stimulants", cost = 160, bRestricted = true, items = {{"morphine", 4}, {"methadone", 2}, {"adrenaline", 2}, {"autoinjector", 2}}},
		{id = "medical_tools", name = "Medical Equipment", cost = 90, items = {{"syringe", 10}, {"diagnostic_kit", 1}, {"reagent_test_kit", 2}}}
	}},

	-- Pallets come from the food department's catalogue and arrive at its delivery points
	{id = "food", name = "Food", entries = {
		{id = "pallet_groceries", name = "Pallet of Groceries", cost = 120, pallet = "groceries"},
		{id = "pallet_meat", name = "Pallet of Meat and Fish", cost = 160, pallet = "meat"},
		{id = "pallet_bakery", name = "Pallet of Bakery and Fruit", cost = 120, pallet = "bakery"},
		{id = "pallet_drinks", name = "Pallet of Drinks", cost = 100, pallet = "drinks"},
		{id = "pallet_rations", name = "Pallet of Rations", cost = 180, pallet = "rations"},
		{id = "pallet_vegetable_seeds", name = "Pallet of Vegetable Seeds", cost = 80, pallet = "vegetable_seeds"},
		{id = "pallet_fruit_seeds", name = "Pallet of Fruit Seeds", cost = 80, pallet = "fruit_seeds"},
		{id = "pallet_nutrients", name = "Pallet of Plant Nutrients", cost = 80, pallet = "nutrients"}
	}},

	{id = "office", name = "Paper and Office", entries = {
		{id = "paper", name = "Paper", cost = 30, items = {{"paper", 20}, {"paper_lined", 10}}},
		{id = "writing", name = "Pens and Notepads", cost = 30, items = {{"pen", 5}, {"pencil", 5}, {"notepad", 5}}},
		{id = "forms", name = "Forms", cost = 25, items = {{"form_f29", 8}, {"form_p14", 8}, {"form_r90", 8}}},
		{id = "filing", name = "Filing Supplies", cost = 40, items = {{"folder", 6}, {"binder", 3}, {"clipboard", 3}, {"envelope", 6}}},
		{id = "data", name = "Data Media", cost = 50, items = {{"diskette_blue", 4}, {"diskette_red", 4}, {"printout", 5}}}
	}},

	{id = "technical", name = "Technical", entries = {
		{id = "fuel_rods", name = "Fuel Rods", cost = 250, items = {{"fuel_rod", 2}}},
		{id = "electrical", name = "Electrical Parts", cost = 80, items = {{"fuse", 10}, {"cable_reel", 2}}},
		{id = "filters", name = "Machine Filters", cost = 90, items = {{"air_filter", 4}, {"water_filter", 4}}},
		{id = "tools", name = "Tools", cost = 80, items = {{"wrench_socket", 3}, {"tape", 4}, {"zip_tie", 5}, {"tool_box", 1}}},
		{id = "oxygen", name = "Oxygen Tanks", cost = 80, items = {{"oxygen_tank", 3}}},
		{id = "modules", name = "Replika Modules", cost = 150, items = {{"module_flashlight", 2}, {"module_radio", 2}, {"module_photo", 1}}}
	}},

	{id = "general", name = "General Goods", entries = {
		{id = "cleaning", name = "Cleaning Supplies", cost = 40, items = {{"broom", 3}, {"bleach", 3}}},
		{id = "gardening", name = "Watering Cans", cost = 30, items = {{"watering_can", 3}}},
		{id = "kitchenware", name = "Kitchenware", cost = 50, items = {{"frying_pan", 2}, {"kettle", 1}, {"mug", 6}, {"tray", 4}}},
		{id = "storage", name = "Boxes", cost = 50, items = {{"cardboard_box", 3}, {"storage_box", 2}, {"storage_box_medical", 1}}},
		{id = "light", name = "Emergency Lights", cost = 50, items = {{"glowstick", 8}, {"flare", 4}}},
		{id = "protection", name = "Protective Gear", cost = 120, items = {{"gasmask", 3}, {"helmet_tier1", 3}}},
		{id = "leisure", name = "Leisure Goods", cost = 60, items = {{"cigarettes", 5}, {"magazine", 3}, {"book", 2}, {"music_player", 1}}}
	}},

	{id = "security", name = "Security", entries = {
		{id = "batons", name = "Stun Batons", cost = 200, bRestricted = true, items = {{"baton", 2}, {"stun_prod", 2}, {"ammo_stun", 4}}},
		{id = "ammo_pistol", name = "Pistol Ammunition", cost = 150, bRestricted = true, items = {{"ammo_10mm", 3}, {"ammo_10mm_mag", 3}}},
		{id = "ammo_smg", name = "8mm Ammunition", cost = 150, bRestricted = true, items = {{"ammo_8mm", 3}, {"ammo_8mm_mag", 3}}},
		{id = "ammo_shotgun", name = "Shotgun Ammunition", cost = 150, bRestricted = true, items = {{"ammo_12gauge", 4}}},
		{id = "helmets", name = "Security Helmets", cost = 200, bRestricted = true, items = {{"helmet_tier3", 3}}}
	}}
}

PLUGIN.entries = {}

for _, category in ipairs(PLUGIN.categories) do
	for _, entry in ipairs(category.entries) do
		PLUGIN.entries[entry.id] = entry
	end
end
