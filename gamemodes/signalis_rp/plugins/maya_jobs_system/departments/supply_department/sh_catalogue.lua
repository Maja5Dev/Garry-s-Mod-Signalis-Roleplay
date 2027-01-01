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
		{id = "common_medicine", name = "Common Medicine", cost = 100, items = {{"painkillers", 3}, {"paracetamol", 3}, {"ibuprofen", 3}, {"aspirin", 3}, {"cough_syrup", 3}, {"amoxicillin", 3}}},
		{id = "psychiatric_medicine", name = "Psychiatric Medicine", cost = 110, items = {{"alprazolam", 3}, {"haloperidol", 3}, {"levetiracetam", 3}, {"sedative", 2}}},
		{id = "strong_medicine", name = "Painkillers and Stimulants", cost = 160, bRestricted = true, items = {{"morphine", 4}, {"methadone", 2}, {"adrenaline", 2}, {"autoinjector", 2}}},
		{id = "medical_tools", name = "Medical Equipment", cost = 90, items = {{"syringe", 10}, {"diagnostic_kit", 1}, {"reagent_test_kit", 2}}},
		{id = "stims", name = "Stims", cost = 170, bRestricted = true, items = {{"stim_replika", 3}, {"stim_gestalt", 3}}},
		{id = "neural_dampeners", name = "Neural Dampeners", cost = 180, bRestricted = true, items = {{"neural_dampener", 2}}},
		{id = "glassware", name = "Laboratory Glassware", cost = 50, items = {{"beaker", 4}, {"flask", 4}}},
		{id = "medical_storage", name = "Medical Containers", cost = 70, items = {{"specimen_container", 1}, {"ampoule_box", 2}, {"sterile_tray", 2}}},
		{id = "trauma", name = "Bleeding and Burn Care", cost = 130, items = {{"tourniquet", 4}, {"hemostatic", 3}, {"burn_ointment", 3}}},
		{id = "wound_care", name = "Suture Kits and Tweezers", cost = 110, items = {{"suture_kit", 2}, {"tweezers", 2}}},
		{id = "solutions", name = "Chemical Solutions", cost = 170, bRestricted = true, items = {{"stimulating_solution", 3}, {"regenerative_solution", 3}}},
		{id = "naloxone", name = "Overdose Treatment", cost = 60, items = {{"naloxone", 3}}},
		{id = "surgery", name = "Surgical Equipment", cost = 220, items = {{"surgical_kit", 1}, {"defibrillator", 1}, {"first_aid_pouch", 1}}}
	}},

	-- Pallets come from the food department's catalogue and arrive at its delivery points
	{id = "food", name = "Food", entries = {
		{id = "pallet_groceries", name = "Pallet of Groceries", cost = 120, pallet = "groceries"},
		{id = "pallet_vegetables", name = "Pallet of Vegetables", cost = 120, pallet = "vegetables"},
		{id = "pallet_meat", name = "Pallet of Meat and Fish", cost = 160, pallet = "meat"},
		{id = "pallet_bakery", name = "Pallet of Bakery and Fruit", cost = 120, pallet = "bakery"},
		{id = "pallet_drinks", name = "Pallet of Drinks", cost = 100, pallet = "drinks"},
		{id = "pallet_rations", name = "Pallet of Rations", cost = 180, pallet = "rations"},
		{id = "pallet_preserves", name = "Pallet of Tins and Field Meals", cost = 160, pallet = "preserves"},
		{id = "pallet_cooking", name = "Pallet of Cooking Ingredients", cost = 110, pallet = "cooking"},
		{id = "pallet_field_seeds", name = "Pallet of Pumpkin and Wheat Seeds", cost = 80, pallet = "field_seeds"},
		{id = "pallet_baking", name = "Pallet of Baking Ingredients", cost = 110, pallet = "baking"},
		{id = "pallet_fresh", name = "Pallet of Fresh Ingredients", cost = 130, pallet = "fresh"},
		{id = "pallet_pantry", name = "Pallet of Coffee, Tea and Seasoning", cost = 90, pallet = "pantry"},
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
		{id = "gas_tanks", name = "Gas Bottles", cost = 120, items = {{"gas_tank", 2}}},
		{id = "firewood", name = "Firewood", cost = 40, items = {{"wood", 20}}},
		{id = "electrical", name = "Electrical Parts", cost = 80, items = {{"fuse", 10}, {"cable_reel", 2}}},
		{id = "filters", name = "Machine Filters", cost = 90, items = {{"air_filter", 4}, {"water_filter", 4}}},
		{id = "tools", name = "Tools", cost = 80, items = {{"wrench_socket", 3}, {"tape", 4}, {"zip_tie", 5}, {"tool_box", 1}}},
		{id = "noisemakers", name = "Alarm Units", cost = 60, items = {{"noisemaker", 2}}},
		{id = "oxygen", name = "Oxygen Tanks", cost = 80, items = {{"oxygen_tank", 3}}},
		{id = "modules", name = "Replika Modules", cost = 150, items = {{"module_flashlight", 2}, {"module_radio", 2}, {"module_photo", 1}}},
		{id = "batteries", name = "Batteries", cost = 70, items = {{"batteries", 10}, {"lead_acid_battery", 1}}},
		{id = "machine_parts", name = "Machine Parts", cost = 110, items = {{"electric_motor", 1}, {"drive_belt", 2}, {"sealing_rings", 4}, {"transformer", 1}}},
		{id = "electronics", name = "Electronics", cost = 70, items = {{"circuit_board", 4}, {"relay", 4}, {"wire_reel", 2}}},
		{id = "power_tools", name = "Power Tools", cost = 130, items = {{"angle_grinder", 1}, {"portable_welder", 1}, {"multimeter", 2}}},
		{id = "door_locks", name = "Door Locks", cost = 90, items = {{"door_lock", 2}}},
		{id = "raw_materials", name = "Raw Materials", cost = 60, items = {{"coal", 3}, {"fabric", 4}, {"metal_can", 8}}}
	}},

	{id = "materials", name = "Crafting Materials", entries = {
		{id = "metal", name = "Metal", cost = 80, items = {{"scrap_metal", 12}, {"metal_sheet", 8}}},
		{id = "crafting_raw_materials", name = "Plastic, Glass and Wood", cost = 60, items = {{"plastic", 12}, {"glass", 6}, {"wood", 8}}},
		{id = "fabric", name = "Fabric and Cardboard", cost = 50, items = {{"fabric", 10}, {"cardboard", 10}}},
		{id = "electronic_components", name = "Electronic Components", cost = 100, items = {{"electronic_parts", 10}, {"circuit_board", 4}, {"copper_wire", 8}, {"battery_cell", 6}, {"magnetic_tape", 4}}},
		{id = "chemicals", name = "Industrial Chemicals", cost = 80, items = {{"chemicals", 10}, {"paint", 4}}},
		{id = "pharmaceuticals", name = "Pharmaceutical Supplies", cost = 90, items = {{"medicinal_compound", 10}, {"empty_bottle", 10}, {"repair_foam", 4}}},
		{id = "crafting_tools", name = "Workshop Tools", cost = 60, items = {{"pliers", 2}, {"soldering_iron", 2}, {"sewing_kit", 2}}},
		{id = "reloading", name = "Reloading Supplies", cost = 180, bRestricted = true, items = {{"gunpowder", 6}, {"bullet_casings", 5}, {"primers", 5}, {"lead", 5}}},
		{id = "pyrotechnics", name = "Pyrotechnic Compound", cost = 100, bRestricted = true, items = {{"pyrotechnic_compound", 6}}},
		{id = "armor_plates", name = "Armor Plates", cost = 200, bRestricted = true, items = {{"armor_plate", 6}}}
	}},

	{id = "general", name = "General Goods", entries = {
		{id = "cleaning", name = "Cleaning Supplies", cost = 40, items = {{"broom", 3}, {"bleach", 3}}},
		{id = "gardening", name = "Watering Cans", cost = 30, items = {{"watering_can", 3}}},
		{id = "can_openers", name = "Can Openers", cost = 25, items = {{"can_opener", 4}}},
		{id = "kitchenware", name = "Kitchenware", cost = 50, items = {{"frying_pan", 2}, {"kettle", 1}, {"mug", 6}, {"tray", 4}}},
		{id = "cookware", name = "Cookware and Tableware", cost = 60, items = {{"cooking_pot", 2}, {"plate", 8}, {"fork", 8}}},
		{id = "spirits", name = "Spirits", cost = 100, bRestricted = true, items = {{"vodka", 3}, {"cider", 6}}},
		{id = "storage", name = "Boxes", cost = 50, items = {{"cardboard_box", 3}, {"storage_box", 2}, {"storage_box_medical", 1}}},
		{id = "light", name = "Emergency Lights", cost = 50, items = {{"glowstick", 8}, {"flare", 4}}},
		{id = "protection", name = "Protective Gear", cost = 120, items = {{"gasmask", 3}, {"helmet_tier1", 3}}},
		{id = "winter_clothes", name = "Winter Clothing", cost = 60, items = {{"thermal_underwear", 4}}},
		{id = "leisure", name = "Leisure Goods", cost = 60, items = {{"cigarettes", 5}, {"tobacco", 3}, {"krauterlikor", 2}, {"magazine", 3}, {"book", 2}, {"music_player", 1}}},
		{id = "hygiene", name = "Hygiene Supplies", cost = 30, items = {{"toilet_paper", 8}, {"paper_towels", 4}}},
		{id = "trunks", name = "Trunks and Baskets", cost = 70, items = {{"storage_trunk", 1}, {"plastic_basket", 3}}},
		{id = "recreation", name = "Games and Plushies", cost = 60, items = {{"die_d6", 4}, {"die_d20", 1}, {"solitaire_deck", 1}, {"teddybear", 1}, {"plush_shark", 1}}},
		{id = "dolls", name = "Dolls", cost = 60, items = {{"chibi_arar", 1}, {"chibi_eulr", 1}, {"chibi_klbr", 1}, {"chibi_star", 1}}},
		{id = "packs", name = "Packs", cost = 90, items = {{"hip_pack", 2}, {"field_pack", 1}}},
		{id = "fire_safety", name = "Fire Extinguishers", cost = 50, items = {{"fire_extinguisher", 2}}},
		{id = "snacks", name = "Protein Bars", cost = 40, items = {{"protein_bar", 10}}}
	}},

	{id = "security", name = "Security", entries = {
		{id = "batons", name = "Stun Batons", cost = 200, bRestricted = true, items = {{"baton", 2}, {"stun_prod", 2}, {"ammo_stun", 4}}},
		{id = "ammo_pistol", name = "Pistol Ammunition", cost = 150, bRestricted = true, items = {{"ammo_10mm", 3}, {"ammo_10mm_mag", 3}}},
		{id = "ammo_smg", name = "8mm Ammunition", cost = 150, bRestricted = true, items = {{"ammo_8mm", 3}, {"ammo_8mm_mag", 3}}},
		{id = "ammo_shotgun", name = "Shotgun Ammunition", cost = 150, bRestricted = true, items = {{"ammo_12gauge", 4}}},
		{id = "gun_care", name = "Gun Cleaning Kits", cost = 90, bRestricted = true, items = {{"gun_cleaning_kit", 2}}},
		{id = "helmets", name = "Security Helmets", cost = 200, bRestricted = true, items = {{"helmet_tier3", 3}}},
		{id = "army_stims", name = "Army Stims", cost = 200, bRestricted = true, items = {{"stim_army", 3}}},
		{id = "expedition", name = "Expedition Packs", cost = 150, bRestricted = true, items = {{"expedition_pack", 2}}}
	}}
}

PLUGIN.entries = {}

for _, category in ipairs(PLUGIN.categories) do
	for _, entry in ipairs(category.entries) do
		PLUGIN.entries[entry.id] = entry
	end
end
