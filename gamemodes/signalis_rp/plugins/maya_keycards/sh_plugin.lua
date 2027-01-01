local PLUGIN = PLUGIN

PLUGIN.name = "Keycards"
PLUGIN.author = "Maya"
PLUGIN.description = "Doors and elevators of the map need an ID card or key with the right access."

ix.lang.AddTable("english", {
	keycardAccess = "Access: %s",
	keycardReader = "Card Reader",
	keycardNone = "None",
	keycardDenied = "Access denied. Required: %s",
	keycardHave = "Your card opens this",
	keycardChange = "Change Access",
	keycardGranted = "The card now has %s access.",
	keycardRevoked = "The card no longer has %s access.",
	keycardPrinted = "The %s access of this card can't be taken away.",

	keycardStaff = "Staff",
	keycardWorker = "Worker",
	keycardMedical = "Medical",
	keycardProtektor = "Protektor",
	keycardCommand = "Command",

	cmdDoorAccess = "Sets who can open the door or elevator button you look at: none, default, or a list of staff, worker, medical, protektor and command. The side you stand on gets the reader.",
	doorAccessNoDoor = "You have to look at a door or an elevator button.",
	doorAccessUnknown = "There is no access called '%s'.",
	doorAccessSet = "Access is now: %s",
	doorAccessDefault = "The access is back to what the map has."
})

ix.config.Add("keycardsEnabled", true, "Whether doors and elevators need cards.", function()
	if (SERVER and PLUGIN.bLoaded) then
		PLUGIN:SetupReaders()
	end
end, {
	category = "Keycards"
})

-- Every kind of access, a door can take more than one of them. The screens of the readers have these colors.
PLUGIN.access = {
	{id = "staff", phrase = "keycardStaff", color = Color(225, 228, 220)},
	{id = "worker", phrase = "keycardWorker", color = Color(240, 160, 40)},
	{id = "medical", phrase = "keycardMedical", color = Color(95, 140, 255)},
	{id = "protektor", phrase = "keycardProtektor", color = Color(225, 60, 50)},
	{id = "command", phrase = "keycardCommand", color = Color(190, 110, 235)}
}

PLUGIN.accessByID = {}

for _, info in ipairs(PLUGIN.access) do
	PLUGIN.accessByID[info.id] = info
end

local WORKER = {"staff", "worker"}
local PROTEKTOR = {"staff", "worker", "medical", "protektor"}
local COMMAND = {"staff", "worker", "medical", "protektor", "command"}

-- What items open. ID cards that aren't in here only have staff access
PLUGIN.cards = {
	id_lstr = WORKER,
	id_arar = WORKER,
	id_eulr = WORKER,
	id_mnhr = WORKER,
	id_wrnr = WORKER,
	id_tubr = {"staff", "medical"},
	id_star = PROTEKTOR,
	id_stcr = PROTEKTOR,
	id_kncr = PROTEKTOR,
	id_klbr = COMMAND,
	id_fklr = COMMAND,
	id_adlr = COMMAND,

	key_maintenance = {"worker"},
	key_air = {"staff"},
	key_earth = {"worker"},
	key_water = {"medical"},
	key_fire = {"protektor"},
	key_gold = COMMAND
}

local STAFF = {"staff"}

-- The department of someone's job is written on their own card, so Gestalts can get to where they work
PLUGIN.departments = {
	electrical_department = "worker",
	maintenance_department = "worker",
	supply_department = "worker",
	medical_department = "medical",
	internal_security_department = "protektor",
	external_threats_department = "protektor"
}

-- {staff = true, ...}, or nil if it isn't a card
function PLUGIN:GetCardAccess(item)
	local printed = self.cards[item.uniqueID] or (item.base == "base_id_cards" and STAFF)
	if (!printed) then return end

	local access = {}

	for _, id in ipairs(printed) do
		access[id] = true
	end

	for id in pairs(item:GetData("access", {})) do
		access[id] = true
	end

	local department = item:GetData("jobAccess")

	if (department) then
		access[department] = true
	end

	return access
end

-- The first card that has any access from the list, worn cards and keys on the keyring count too
function PLUGIN:FindCard(client, list, ignored)
	for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
		local access = item != ignored and self:GetCardAccess(item)

		if (access) then
			for _, id in ipairs(list) do
				if (access[id]) then
					return item
				end
			end
		end
	end
end

-- "Worker, Medical" from {"worker", "medical"}. The server needs to know who reads it
function PLUGIN:GetAccessText(list, client)
	local names = {}

	for _, info in ipairs(self.access) do
		if (table.HasValue(list, info.id)) then
			names[#names + 1] = SERVER and L(info.phrase, client) or L(info.phrase)
		end
	end

	if (#names == 0) then
		return SERVER and L("keycardNone", client) or L("keycardNone")
	end

	return table.concat(names, ", ")
end

-- Staff can change every card, Command can do it with a card of their own
local function CanChangeCards(client, item)
	return client:IsStaff() or PLUGIN:FindCard(client, {"command"}, item) != nil
end

local function AddCardFunction(item)
	item.functions.Access = {
		name = "keycardChange",
		icon = "icon16/key.png",
		isMulti = true,
		multiOptions = function()
			local options = {}

			for _, info in ipairs(PLUGIN.access) do
				options[#options + 1] = {name = info.phrase, data = {access = info.id}}
			end

			return options
		end,
		OnRun = function(itemTable, data)
			local client = itemTable.player
			local info = istable(data) and PLUGIN.accessByID[data.access]
			if (!info) then return false end

			-- a copy, the old table is still used by everyone who was sent it
			local access = table.Copy(itemTable:GetData("access", {}))
			local name = L(info.phrase, client)

			if (access[info.id]) then
				access[info.id] = nil
			elseif (PLUGIN:GetCardAccess(itemTable)[info.id]) then
				client:NotifyLocalized("keycardPrinted", name)
				return false
			else
				access[info.id] = true
			end

			itemTable:SetData("access", access)
			client:NotifyLocalized(access[info.id] and "keycardGranted" or "keycardRevoked", name)
			ix.log.Add(client, "keycardChange", itemTable, info.id, access[info.id])

			return false
		end,
		OnCanRun = function(itemTable)
			return !IsValid(itemTable.entity) and IsValid(itemTable.player) and CanChangeCards(itemTable.player, itemTable)
		end
	}
end

function PLUGIN:InitializedPlugins()
	timer.Simple(0, function()
		for _, item in pairs(ix.item.list) do
			if (item.base == "base_id_cards") then
				AddCardFunction(item)
			end
		end
	end)
end

ix.command.Add("DoorAccess", {
	description = "@cmdDoorAccess",
	adminOnly = true,
	arguments = ix.type.text,
	argumentNames = {"access"},
	OnRun = function(self, client, text)
		text = text:lower()

		local access

		if (text == "none") then
			access = {}
		elseif (text != "default") then
			access = {}

			for id in text:gmatch("[^%s,]+") do
				if (!PLUGIN.accessByID[id]) then
					return "@doorAccessUnknown", id
				end

				access[#access + 1] = id
			end

			if (#access == 0) then
				return "@doorAccessUnknown", text
			end
		end

		if (!PLUGIN:SetAccess(client, access)) then
			return "@doorAccessNoDoor"
		elseif (!access) then
			return "@doorAccessDefault"
		end

		return "@doorAccessSet", PLUGIN:GetAccessText(access, client)
	end
})

ix.util.Include("sv_maps.lua")
ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
