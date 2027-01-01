local PLUGIN = PLUGIN

-- The pictures on the screen of the terminals, 16 by 16 pixels each. Every letter is a color, everything else is empty.
local PIXELS = {
	k = Color(16, 13, 17),
	d = Color(58, 48, 54),
	g = Color(140, 134, 130),
	w = Color(226, 222, 214),
	r = Color(214, 48, 50),
	o = Color(128, 26, 32),
	b = Color(62, 104, 170),
	n = Color(34, 58, 104),
	y = Color(224, 176, 70),
	e = Color(104, 176, 112)
}

local SIZE = 16

local function Diskette(light, dark)
	local rows = {
		".LLLLLLLLLLLLL..",
		"LLLgggggggkgLLL.",
		"LLLgggggggkgLLLD",
		"LLLgggggggkgLLLD",
		"LLLgggggggkgLLLD",
		"LLLgggggggggLLLD",
		"LLLLLLLLLLLLLLLD",
		"LLLLLLLLLLLLLLLD",
		"LLwwwwwwwwwwwLLD",
		"LLwwwwwwwwwwwLLD",
		"LLwgggggggggwLLD",
		"LLwwwwwwwwwwwLLD",
		"LLwggggggwwwwLLD",
		"LLwwwwwwwwwwwLLD",
		"LLwwwwwwwwwwwLLD",
		".DDDDDDDDDDDDDD."
	}

	for i, row in ipairs(rows) do
		rows[i] = row:gsub("L", light):gsub("D", dark)
	end

	return rows
end

local icons = {
	disketteRed = Diskette("r", "o"),
	disketteBlue = Diskette("b", "n"),

	-- an envelope
	communications = {
		"................",
		"................",
		"wwwwwwwwwwwwwwww",
		"wgwwwwwwwwwwwwgw",
		"wwgwwwwwwwwwwgww",
		"wwwgwwwwwwwwgwww",
		"wwwwgwwwwwwgwwww",
		"wwwwwgwrrwgwwwww",
		"wwwwgwrrrrwgwwww",
		"wwwgwwrrrrwwgwww",
		"wwgwwwwrrwwwwgww",
		"wgwwwwwwwwwwwwgw",
		"wwwwwwwwwwwwwwww",
		"gggggggggggggggg",
		"................",
		"................"
	},

	-- a camera on its mount
	cameras = {
		"................",
		"................",
		"..wwwwwwwwwww...",
		".wwwwwwwwwwwwkkk",
		".wrwwwwwwwwwwkbk",
		".wwwwwwwwwwwwkbk",
		".wwwwwwwwwwwwkkk",
		"..ggggggggggg...",
		".....ggg........",
		".....ggg........",
		"......ggg.......",
		".dd....ggg......",
		".dddddddggg.....",
		".ddddddddgg.....",
		".dd.............",
		"................"
	},

	-- two notes
	music = {
		"................",
		".....rrrrrrrrrr.",
		".....rrrrrrrrrr.",
		".....rr......rr.",
		".....rrrrrrrrrr.",
		".....ww......ww.",
		".....ww......ww.",
		".....ww......ww.",
		".....ww......ww.",
		".....ww......ww.",
		"..wwwww...wwwww.",
		".wwwwww..wwwwww.",
		".wwwwww..wwwwww.",
		".wwwwww..wwwwww.",
		"..wwww....wwww..",
		"................"
	},

	-- a sheet of paper with a folded corner
	data = {
		"..wwwwwwwww.....",
		"..wwwwwwwwwg....",
		"..wwwwwwwwwgg...",
		"..wwwwwwwwwggg..",
		"..wrrrrrwwwwww..",
		"..wwwwwwwwwwww..",
		"..wggggggggggw..",
		"..wwwwwwwwwwww..",
		"..wgggggggggww..",
		"..wwwwwwwwwwww..",
		"..wggggggggggw..",
		"..wwwwwwwwwwww..",
		"..wgggggwwwwww..",
		"..wwwwwwwwwwww..",
		"..wwwwwwwwwwww..",
		"................"
	},

	-- a program without a picture of its own
	program = {
		"................",
		"wwwwwwwwwwwwwwww",
		"wrrrrrrrrrrrrrkw",
		"wrrrrrrrrrrrrrrw",
		"wwwwwwwwwwwwwwww",
		"wkkkkkkkkkkkkkkw",
		"wkekkkkkkkkkkkkw",
		"wkkekkkkkkkkkkkw",
		"wkkkekkkkkkkkkkw",
		"wkkekkkkkkkkkkkw",
		"wkekkeeeekkkkkkw",
		"wkkkkkkkkkkkkkkw",
		"wkkkkkkkkkkkkkkw",
		"wwwwwwwwwwwwwwww",
		"gggggggggggggggg",
		"................"
	},

	warning = {
		"................",
		".......yy.......",
		"......yyyy......",
		"......yyyy......",
		".....yykkyy.....",
		".....yykkyy.....",
		"....yyykkyyy....",
		"....yyykkyyy....",
		"...yyyykkyyyy...",
		"...yyyykkyyyy...",
		"..yyyyyyyyyyyy..",
		"..yyyyykkyyyyy..",
		".yyyyyykkyyyyyy.",
		".yyyyyyyyyyyyyy.",
		"................",
		"................"
	}
}

-- Pixels of the same color next to each other are drawn as one
local function ToRuns(rows)
	local runs = {}

	for y, row in ipairs(rows) do
		local x = 1

		while (x <= SIZE) do
			local letter = row:sub(x, x)
			local last = x

			while (last < SIZE and row:sub(last + 1, last + 1) == letter) do
				last = last + 1
			end

			if (PIXELS[letter]) then
				runs[#runs + 1] = {x = x - 1, y = y - 1, width = last - x + 1, color = PIXELS[letter]}
			end

			x = last + 1
		end
	end

	return runs
end

for name, rows in pairs(icons) do
	icons[name] = ToRuns(rows)
end

PLUGIN.iconSize = SIZE

-- scale is how large a pixel is, alpha goes from 0 to 1
function PLUGIN:DrawTerminalIcon(name, x, y, scale, alpha)
	for _, run in ipairs(icons[name] or icons.program) do
		surface.SetDrawColor(run.color.r, run.color.g, run.color.b, 255 * (alpha or 1))
		surface.DrawRect(x + run.x * scale, y + run.y * scale, run.width * scale, scale)
	end
end

function PLUGIN:GetDisketteIcon(item)
	return item.skin == 1 and "disketteBlue" or "disketteRed"
end
