
-- Lets players pick the font of the HUD and the menus. This is in the libs so it loads before the plugins, some of them
-- create their fonts as soon as they are loaded.

ix.lang.AddTable("english", {
	optInterfaceFont = "Interface font",
	optdInterfaceFont = "The font of the HUD and the menus. Open menus change once they are opened again.",
	optInterfaceFontName = "Interface font (custom)",
	optdInterfaceFontName = "The name of any font installed on your computer, press enter to use it. It's used instead of the one picked in the list, leave it empty to use the list.",
	interfaceFontDefault = "Default"
})

-- These come with the game, the server content or Windows
local FONTS = {
	"Arial",
	"Bahnschrift",
	"Calibri",
	"Comic Sans MS",
	"Consolas",
	"Coolvetica",
	"Georgia",
	"Lucida Console",
	"Munro Small",
	"Perfect DOS VGA 437",
	"Pokémon DP Pro",
	"Roboto",
	"Segoe UI",
	"Tahoma",
	"Times New Roman",
	"Trebuchet MS",
	"Verdana",
	"Visitor TT2 BRK"
}

-- Every font of the HUD and the menus starts with one of these
local INTERFACE_FONTS = {"^ix", "^HealthStatus", "^quiz", "^SignalisPokemon", "^prChat"}

-- Except for the screens of machines, texts in the world and the ones that need letters with the same width
local OTHER_FONTS = {
	"^ix3D2D", "^ixMono", "^ixTerminal", "^ixStatusMonitor", "^ixRationDispenser", "^ixVendingMachine", "^ixRadioRepeater",
	"^ixFloatingScene", "^ixMemoryText"
}

-- kept when this file is reloaded, otherwise it would replace itself
ix.util.createFont = ix.util.createFont or surface.CreateFont
ix.util.interfaceFonts = ix.util.interfaceFonts or {}

local createFont = ix.util.createFont
local interfaceFonts = ix.util.interfaceFonts
local currentFace = ""

local function MatchesAny(name, patterns)
	for _, pattern in ipairs(patterns) do
		if (name:find(pattern)) then
			return true
		end
	end

	return false
end

local function IsInterfaceFont(name, data)
	-- the icons are letters of this font
	if (data.font == "fontello") then return false end

	return MatchesAny(name, INTERFACE_FONTS) and !MatchesAny(name, OTHER_FONTS)
end

-- Returns an empty string for the default fonts
local function GetFace()
	local name = string.Trim(ix.option.Get("interfaceFontName", ""))

	-- the game does not support longer names
	return name != "" and name:sub(1, 31) or ix.option.Get("interfaceFont", "")
end

local function CreateInterfaceFont(name)
	local data = table.Copy(interfaceFonts[name])
	local face = GetFace()

	if (face != "") then
		data.font = face
		-- only the default pixel fonts are made to look good without it
		data.antialias = true
	end

	createFont(name, data)
end

function surface.CreateFont(name, data)
	if (!isstring(name) or !istable(data) or !IsInterfaceFont(name, data)) then
		return createFont(name, data)
	end

	-- the original is needed to go back to the default. It's a copy because some files use one table for many fonts
	interfaceFonts[name] = table.Copy(data)
	CreateInterfaceFont(name)
end

local function UpdateInterfaceFonts()
	local face = GetFace()
	if (face == currentFace) then return end

	currentFace = face

	for name in pairs(interfaceFonts) do
		CreateInterfaceFont(name)
	end
end

ix.option.Add("interfaceFont", ix.type.array, "", {
	category = "appearance",
	populate = function()
		local entries = {[""] = L("interfaceFontDefault")}

		for _, name in ipairs(FONTS) do
			entries[name] = name
		end

		return entries
	end,
	OnChanged = UpdateInterfaceFonts
})

ix.option.Add("interfaceFontName", ix.type.string, "", {
	category = "appearance",
	OnChanged = UpdateInterfaceFonts
})

-- The options are loaded after the plugins, so the fonts that already exist still have the default one
hook.Add("LoadFonts", "ixInterfaceFont", UpdateInterfaceFonts)
