local PLUGIN = PLUGIN

PLUGIN.name = "Area Colors"
PLUGIN.author = "Maya"
PLUGIN.description = "Every kind of room has its own color, like in the game."

ix.lang.AddTable("english", {
	areaTint = "Color of the light (white is automatic)",
	optAreaColorsEnabled = "Enable area colors",
	optdAreaColorsEnabled = "Gives every kind of room its own color.",
	optAreaColorsStrength = "Area color strength",
	optdAreaColorsStrength = "How strong the colors of the rooms are."
})

ix.config.Add("areaColorsEnabled", true, "Whether every kind of room has its own color.", nil, {
	category = "Visual Effects"
})

local GREEN = Color(150, 215, 150)
local YELLOW = Color(240, 225, 120)
local RED = Color(255, 110, 90)
local BLUE = Color(110, 165, 255)
local TEAL = Color(125, 220, 205)
local AMBER = Color(255, 160, 105)
local VIOLET = Color(190, 160, 255)

-- Parts of names and their color, the first one that fits is used. The names come from areas made with /AreaEdit, the signs
-- on the doors or the floor, see maya_facility_map
PLUGIN.colors = {
	{"elevator", false}, -- false keeps the normal colors

	{"shower", BLUE},
	{"bathroom", BLUE},
	{"toilet", BLUE},
	{"morgue", BLUE},
	{"freezer", BLUE},

	{"storage", RED},
	{"generator", RED},
	{"workshop", RED},
	{"security", RED},
	{"shooting range", RED},
	{"armory", RED},

	{"surgery", TEAL},
	{"examination", TEAL},
	{"icu", TEAL},
	{"laboratory", TEAL},
	{"medical", TEAL},

	{"reception", GREEN},
	{"office", GREEN},
	{"conference", GREEN},
	{"archive", GREEN},
	{"library", GREEN},

	{"dorms", AMBER},
	{"cafeteria", AMBER},
	{"kitchen", AMBER},
	{"break room", AMBER},
	{"factory", AMBER},

	{"falke", VIOLET},
	{"adler", VIOLET},

	{"corridor", YELLOW},
	{"hallway", YELLOW}
}

-- Rooms without a name, on maps that have names on the others
PLUGIN.corridorColor = YELLOW

-- Areas can have a color that is more important than their name
function PLUGIN:SetupAreaProperties()
	ix.area.AddProperty("areaTint", ix.type.color, Color(255, 255, 255))
end

ix.util.Include("cl_plugin.lua")
