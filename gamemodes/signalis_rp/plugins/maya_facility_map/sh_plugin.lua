local PLUGIN = PLUGIN

PLUGIN.name = "Facility Map"
PLUGIN.author = "Maya"
PLUGIN.description = "A map in the tab menu with every floor and room of the facility, made from the walls and doors of the map itself."
PLUGIN.license = [[meow]]

-- What the signs on the doors of Menger say, by the name of their texture. They are on the side you enter from.
PLUGIN.signs = {
	adlerdoor = "Adler",
	aradoor = "Ara Dorms",
	archivedoor = "Archive",
	bathroomdoor = "Bathroom",
	breakdoor = "Break Room",
	cafeteriadoor = "Cafeteria",
	conferencedoor = "Conference",
	elevatordoor = "Elevator",
	euledoor = "Eule Dorms",
	examdoorsmall = "Examination",
	falkedoor = "Falke", -- these two only have a symbol on them
	falkemengerdoor = "Falke",
	generatordoor = "Generators",
	gestaltdoor = "Gestalt Dorms",
	icudoor = "ICU/HDU",
	kitchendoor = "Kitchen",
	kolibridoor = "Kolibri Dorms",
	labratorydoorsmall = "Laboratory",
	librarydoor = "Library",
	morguedoor = "Morgue",
	officedoorbig = "Office",
	officedoorsmall = "Office",
	secdoor = "Security",
	shootdoor = "Shooting Range",
	showersdoor = "Showers",
	starlingdoor = "Starling Dorms",
	storagedoorsmall = "Storage",
	storchdoor = "Storch Dorms",
	surgerydoor = "Surgery"
}

-- Names of the floors by how high they are, for maps that start with the key. These are on the wall map next to the elevators,
-- except for the upper and lower factory.
PLUGIN.floors = {
	rp_menger = {
		{z = 1472, name = "Upper Factory", color = Color(150, 150, 150)},
		{z = 1312, name = "Factory", color = Color(150, 150, 150)},
		{z = 1184, name = "Lower Factory", color = Color(150, 150, 150)},
		{z = 1016, name = "Medical", color = Color(0, 165, 95)},
		{z = 720, name = "Staff", color = Color(150, 85, 55)},
		{z = 424, name = "Protektor", color = Color(235, 95, 20)},
		{z = 128, name = "Command", color = Color(120, 125, 130)}
	}
}

-- Rooms without a sign, by a position inside of them. Areas made with /AreaEdit also name the room they are in.
PLUGIN.rooms = {
	rp_menger_d = {
		{x = 2060, y = 1000, z = 424, name = "Workshop"}
	}
}

-- Symbols over the names of rooms, the first one with a part of the name is used. They all have to be 11 wide
PLUGIN.symbols = {
	{names = {"elevator"}, symbol = {
		".....#.....",
		"....###....",
		"...#####...",
		"..#######..",
		"...........",
		"..#######..",
		"...#####...",
		"....###....",
		".....#....."
	}},
	{names = {"examination", "icu", "surgery", "medical"}, symbol = {
		"....###....",
		"....###....",
		"....###....",
		".#########.",
		".#########.",
		".#########.",
		"....###....",
		"....###....",
		"....###...."
	}},
	{names = {"laboratory"}, symbol = {
		"...#####...",
		"....#.#....",
		"....#.#....",
		"....#.#....",
		"...#...#...",
		"..#.....#..",
		".#########.",
		".#########.",
		"..#######.."
	}},
	{names = {"morgue"}, symbol = {
		"....###....",
		"....###....",
		".#########.",
		".#########.",
		"....###....",
		"....###....",
		"....###....",
		"....###....",
		"....###...."
	}},
	{names = {"generator"}, symbol = {
		"......##...",
		".....##....",
		"....##.....",
		"...######..",
		"..######...",
		".....##....",
		"....##.....",
		"...##......",
		"..##......."
	}},
	{names = {"shower", "bathroom", "toilet"}, symbol = {
		".....#.....",
		".....#.....",
		"....###....",
		"...#####...",
		"..#######..",
		"..#.#####..",
		"..#..####..",
		"...#####...",
		"....###...."
	}},
	{names = {"dorms"}, symbol = {
		"#..........",
		"#..........",
		"#.##.......",
		"#.##.#####.",
		"#.##.######",
		"###########",
		"###########",
		"#.........#",
		"#.........#"
	}},
	{names = {"cafeteria", "kitchen", "break room"}, symbol = {
		"..#...#....",
		"...#...#...",
		"...........",
		".########..",
		".#########.",
		".#######..#",
		".#########.",
		".########..",
		"..######..."
	}},
	{names = {"storage", "workshop", "armory"}, symbol = {
		"###########",
		"#....#....#",
		"#....#....#",
		"#...###...#",
		"#.........#",
		"#.........#",
		"#.........#",
		"#.........#",
		"###########"
	}},
	{names = {"security", "shooting range"}, symbol = {
		".....#.....",
		"...#####...",
		"..#.....#..",
		".#...#...#.",
		"##..###..##",
		".#...#...#.",
		"..#.....#..",
		"...#####...",
		".....#....."
	}},
	{names = {"office", "archive", "library", "conference"}, symbol = {
		"..######...",
		"..#....##..",
		"..#....###.",
		"..#......#.",
		"..#.####.#.",
		"..#......#.",
		"..#.####.#.",
		"..#......#.",
		"..########."
	}}
}

ix.config.Add("facilityMapEnabled", true, "Whether the tab menu has a map of the facility.", nil, {
	category = "Facility Map"
})

ix.util.Include("cl_bsp.lua")
ix.util.Include("cl_generator.lua")
ix.util.Include("cl_plugin.lua")
