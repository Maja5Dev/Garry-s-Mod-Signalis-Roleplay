local PLUGIN = PLUGIN

-- What can be made, and the item base it uses. Kinds without their base in this gamemode aren't shown.
PLUGIN.kinds = {
	{id = "misc", base = "base_misc"},
	{id = "material", base = "base_materials"},
	{id = "ingredient", base = "base_ingredients"},
	{id = "tool", base = "base_tools"},
	{id = "technical", base = "base_technical"},
	{id = "food", base = "base_food"},
	{id = "drink", base = "base_drinkable"},
	{id = "medical", base = "base_medical"},
	{id = "container", base = "base_containers"},
	{id = "writing", base = "base_writing"},
	{id = "weapon", base = "base_weapons"},
	{id = "ammo", base = "base_ammo"}
}

function PLUGIN:GetKind(id)
	for _, kind in ipairs(self.kinds) do
		if (kind.id == id and ix.item.base[kind.base]) then
			return kind
		end
	end
end

function PLUGIN:GetKindByBase(base)
	for _, kind in ipairs(self.kinds) do
		if (kind.base == base and ix.item.base[base]) then
			return kind
		end
	end
end

local function GetCategories()
	local options, found = {}, {}

	for _, item in pairs(ix.item.list) do
		if (isstring(item.category) and !found[item.category]) then
			found[item.category] = true
			options[#options + 1] = {item.category, item.category}
		end
	end

	return options
end

local function GetMedicaments()
	local options = {}

	for id, medicament in pairs(SH_KAHS_MEDICAMENTS or {}) do
		options[#options + 1] = {id, medicament.name or id}
	end

	return options
end

local function GetBases()
	local options = {}

	for _, kind in ipairs(PLUGIN.kinds) do
		if (ix.item.base[kind.base]) then
			options[#options + 1] = {kind.base, CLIENT and L("forgeKind_" .. kind.id) or kind.id}
		end
	end

	return options
end

-- only what an item already uses, a typo would make ammo that fits nothing
local function GetAmmoTypes()
	local options, found = {}, {}

	for _, item in pairs(ix.item.list) do
		if (item.base == "base_ammo" and isstring(item.ammo) and !found[item.ammo]) then
			found[item.ammo] = true
			options[#options + 1] = {item.ammo, item.ammo}
		end
	end

	return options
end

local function GetWeaponCategories()
	return {
		{"primary", "primary"},
		{"secondary", "secondary"},
		{"sidearm", "sidearm"},
		{"melee", "melee"},
		{"grenade", "grenade"},
		{"tool", "tool"}
	}
end

local function GetStations()
	local options = {}
	local craft = ix.plugin.Get("ixcraft")

	if (!craft) then return options end

	for id, station in pairs(craft.craft.stations) do
		options[#options + 1] = {id, station.name}
	end

	for id, station in pairs(craft.craft.stationEntities or {}) do
		options[#options + 1] = {id, station.name}
	end

	return options
end

local EDIBLE = {food = true, drink = true}
-- these have nothing to do on their own
local USABLE = {misc = true, material = true, ingredient = true, tool = true, technical = true}

-- key: in the definition and on the item, unless it has its own Apply. Labels are the forge_<key> phrases.
-- kinds: which kinds have it, all of them if not set
-- locked: can't be changed while there are copies of the item, they'd break
-- invert: the item wants it negative, eating something with -20 hunger fills it up
-- Apply(item, value): for anything that isn't just a value on the item
-- Read(item): the same the other way around, for copying items made in files
PLUGIN.fields = {
	{key = "name", type = "string", max = 64, required = true, section = "general"},
	{key = "description", type = "text", max = 1024, section = "general",
		Apply = function(item, value, kind)
			-- it goes through string.format later
			value = value:gsub("%%", "%%%%")

			-- documents say with it if they have been written on
			if (kind.id == "writing") then
				value = value:gsub("%%%%s", "%%s", 1)
			end

			item.description = value
		end},
	{key = "model", type = "model", max = 200, required = true, section = "general"},
	{key = "skin", type = "number", min = 0, max = 31, default = 0, section = "general"},
	{key = "category", type = "choice", GetOptions = GetCategories, section = "general"},
	{key = "width", type = "number", min = 1, max = 8, default = 1, locked = true, section = "general"},
	{key = "height", type = "number", min = 1, max = 8, default = 1, locked = true, section = "general"},
	{key = "weight", type = "number", min = 0, max = 100, decimals = 2, default = 0.1, section = "general"},

	{key = "addHunger", type = "number", min = -100, max = 100, default = 0, invert = true, kinds = EDIBLE, section = "effects"},
	{key = "addThirst", type = "number", min = -100, max = 100, default = 0, invert = true, kinds = EDIBLE, section = "effects"},
	{key = "addHealth", type = "number", min = 0, max = 200, default = 0,
		kinds = {food = true, drink = true, medical = true}, section = "effects"},
	{key = "addStamina", type = "number", min = -100, max = 100, default = 0, kinds = EDIBLE, section = "effects"},
	{key = "eatSound", type = "sound", max = 200, kinds = EDIBLE, section = "effects"},

	{key = "eatMessage", type = "string", max = 200, kinds = {food = true}, section = "effects"},
	{key = "sealedCan", type = "bool", default = false, kinds = {food = true}, section = "effects"},
	{key = "hotMeal", type = "bool", default = false, kinds = {food = true}, section = "effects"},
	{key = "hotSanity", type = "number", min = 0, max = 50, default = 0, kinds = {food = true}, section = "effects"},
	{key = "emptyItem", type = "item", kinds = {food = true}, section = "effects"},
	{key = "substance", type = "choice", GetOptions = GetMedicaments, kinds = {food = true}, section = "effects"},

	{key = "addSleep", type = "number", min = -600, max = 600, default = 0, kinds = {drink = true}, section = "effects"},
	{key = "alcoholic", type = "bool", default = false, kinds = {drink = true}, section = "effects"},

	{key = "treatsAs", type = "choice", GetOptions = GetMedicaments, kinds = {medical = true}, section = "effects",
		-- the healing system has the list of items on the medicament, RegisterItem puts it there
		Apply = function() end,
		Read = function(item)
			for id, medicament in pairs(SH_KAHS_MEDICAMENTS or {}) do
				if (medicament.items and table.HasValue(medicament.items, item.uniqueID)) then
					return id
				end
			end
		end},
	{key = "onlyTreats", type = "bool", default = false, kinds = {medical = true}, section = "effects"},
	{key = "addSanity", type = "number", min = 0, max = 100, default = 0, kinds = {medical = true}, section = "effects",
		Apply = function(item, value)
			item.addSanity = value
			item.sanityMedicine = value > 0
		end},
	{key = "replikaOnly", type = "bool", default = false, kinds = {medical = true}, section = "effects"},
	{key = "applySound", type = "sound", max = 200, default = "items/medshot4.wav", kinds = {medical = true}, section = "effects"},

	{key = "invWidth", type = "number", min = 1, max = 10, default = 2, locked = true, kinds = {container = true}, section = "container"},
	{key = "invHeight", type = "number", min = 1, max = 10, default = 2, locked = true, kinds = {container = true}, section = "container"},
	{key = "accepts", type = "choice", GetOptions = GetBases, kinds = {container = true}, section = "container",
		Apply = function(item, value)
			item.AcceptableBases = {[value] = true}
		end,
		Read = function(item)
			return istable(item.AcceptableBases) and next(item.AcceptableBases) or nil
		end},

	{key = "maxPages", type = "number", min = 1, max = 20, default = 3, kinds = {writing = true}, section = "writing"},
	{key = "canChangeTitle", type = "bool", default = false, kinds = {writing = true}, section = "writing"},
	{key = "pages", type = "pages", max = 2000, maxCount = 20, kinds = {writing = true}, section = "writing",
		Read = function(item)
			if (!istable(item.pages)) then return end

			local pages = {}

			for _, page in ipairs(item.pages) do
				if (istable(page)) then
					-- lines are either text or {text, color, align}
					local lines = {}

					for _, line in ipairs(page) do
						lines[#lines + 1] = tostring(istable(line) and line[1] or line)
					end

					page = table.concat(lines, "\n")
				end

				pages[#pages + 1] = page
			end

			return pages
		end},

	{key = "class", type = "weapon", required = true, locked = true, kinds = {weapon = true}, section = "weapon"},
	{key = "weaponCategory", type = "choice", GetOptions = GetWeaponCategories, default = "secondary", locked = true,
		kinds = {weapon = true}, section = "weapon"},
	{key = "isGrenade", type = "bool", default = false, locked = true, kinds = {weapon = true}, section = "weapon"},

	{key = "ammo", type = "choice", GetOptions = GetAmmoTypes, required = true, kinds = {ammo = true}, section = "weapon"},
	{key = "ammoAmount", type = "number", min = 1, max = 1000, default = 30, kinds = {ammo = true}, section = "weapon"},

	{key = "canSlice", type = "bool", default = false, kinds = {tool = true}, section = "tool"},
	{key = "toolWear", type = "number", min = 0, max = 100, default = 0, kinds = {tool = true}, section = "tool",
		-- the item condition plugin has its own list, see RegisterItem
		Apply = function() end,
		Read = function(item)
			local condition = ix.plugin.Get("maya_item_condition")

			return condition and condition.tools[item.uniqueID]
		end},

	-- everything in here only does something if it has a name
	{key = "useName", type = "string", max = 32, kinds = USABLE, section = "use"},
	{key = "useTime", type = "number", min = 0, max = 60, default = 0, kinds = USABLE, section = "use"},
	{key = "useMe", type = "string", max = 200, kinds = USABLE, section = "use"},
	{key = "useSound", type = "sound", max = 200, kinds = USABLE, section = "use"},
	{key = "useHealth", type = "number", min = 0, max = 100, default = 0, kinds = USABLE, section = "use"},
	{key = "useSanity", type = "number", min = -100, max = 100, default = 0, kinds = USABLE, section = "use"},
	{key = "useGive", type = "item", kinds = USABLE, section = "use"},
	{key = "useConsume", type = "bool", default = true, kinds = USABLE, section = "use"},

	{key = "recipeItems", type = "items", maxCount = 10, maxAmount = 50, section = "recipe", Apply = function() end},
	{key = "recipeTools", type = "items", maxCount = 5, maxAmount = 1, section = "recipe", Apply = function() end},
	{key = "recipeStation", type = "choice", GetOptions = GetStations, section = "recipe", Apply = function() end},
	{key = "recipeAmount", type = "number", min = 1, max = 20, default = 1, section = "recipe", Apply = function() end}
}

function PLUGIN:GetFields(kindID)
	local fields = {}

	for _, field in ipairs(self.fields) do
		if (!field.kinds or field.kinds[kindID]) then
			fields[#fields + 1] = field
		end
	end

	return fields
end

function PLUGIN:GetValue(definition, field)
	local value = definition[field.key]

	if (value == nil) then
		return field.default
	end

	return value
end

-- Each one returns the value as it gets saved, or nil if it can't be used
local sanitizers = {}

function sanitizers.text(field, value)
	if (!isstring(value)) then return end

	-- gsub also returns a number, string.Trim would take it as what to trim
	value = utf8.force(value):gsub("[%z\1-\8\11-\31]", "")
	value = string.Trim(value)

	if (utf8.len(value) > field.max) then
		value = value:utf8sub(1, field.max)
	end

	return value != "" and value or nil
end

-- names end up in string.format in a lot of places, a % would be an error there
function sanitizers.string(field, value)
	return isstring(value) and sanitizers.text(field, value:gsub("%%", ""):gsub("%s+", " ")) or nil
end

function sanitizers.number(field, value)
	value = tonumber(value)

	-- NaN isn't equal to itself
	if (!value or value != value) then return end

	return math.Round(math.Clamp(value, field.min, field.max), field.decimals or 0)
end

function sanitizers.bool(field, value)
	if (isbool(value)) then return value end
end

function sanitizers.choice(field, value)
	for _, option in ipairs(field.GetOptions()) do
		if (option[1] == value) then return value end
	end
end

function sanitizers.item(field, value)
	return isstring(value) and ix.item.list[value] and value or nil
end

function sanitizers.weapon(field, value)
	return isstring(value) and weapons.GetStored(value) and value or nil
end

local function SanitizePath(field, value, folder)
	value = sanitizers.string(field, value)
	if (!value) then return end

	value = value:gsub("\\", "/"):lower()

	return !value:find("..", 1, true) and file.Exists(folder .. value, "GAME") and value or nil
end

function sanitizers.model(field, value)
	value = SanitizePath(field, value, "")

	return value and value:EndsWith(".mdl") and value or nil
end

function sanitizers.sound(field, value)
	return SanitizePath(field, value, "sound/")
end

function sanitizers.items(field, value)
	if (!istable(value)) then return end

	local items, found = {}, {}

	for _, info in ipairs(value) do
		if (#items >= field.maxCount) then break end
		if (!istable(info) or !isstring(info[1]) or !ix.item.list[info[1]] or found[info[1]]) then continue end

		found[info[1]] = true
		items[#items + 1] = {info[1], math.Clamp(math.floor(tonumber(info[2]) or 1), 1, field.maxAmount)}
	end

	return #items > 0 and items or nil
end

function sanitizers.pages(field, value)
	if (!istable(value)) then return end

	local pages = {}

	for _, page in ipairs(value) do
		if (#pages >= field.maxCount) then break end

		-- an empty one in between is still a page
		pages[#pages + 1] = sanitizers.text(field, page) or ""
	end

	while (pages[#pages] == "") do
		pages[#pages] = nil
	end

	return #pages > 0 and pages or nil
end

-- Makes a definition out of anything a client sends. Returns nil, a phrase and its argument if that isn't possible
function PLUGIN:Sanitize(raw)
	local kind = istable(raw) and self:GetKind(raw.kind)
	if (!kind) then return nil, "forgeBadKind" end

	local definition = {kind = kind.id}

	for _, field in ipairs(self:GetFields(kind.id)) do
		local value = raw[field.key]
		local result = sanitizers[field.type](field, value)

		-- told about it instead of quietly saving it without
		if (result == nil and (field.required or (value != nil and value != "" and !(istable(value) and table.IsEmpty(value))))) then
			return nil, "forgeBadField", "forge_" .. field.key
		end

		definition[field.key] = result
	end

	-- it could never be used
	if (!definition.treatsAs) then
		definition.onlyTreats = nil
	end

	return definition
end
