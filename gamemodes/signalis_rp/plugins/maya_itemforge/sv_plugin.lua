local PLUGIN = PLUGIN

util.AddNetworkString("ixItemForgeOpen")
util.AddNetworkString("ixItemForgeSync")
util.AddNetworkString("ixItemForgeRemove")
util.AddNetworkString("ixItemForgeSave")
util.AddNetworkString("ixItemForgeSaved")
util.AddNetworkString("ixItemForgeAction")

local DATA_KEY = "itemforge"
local BACKUP_KEY = "itemforge_backup"
local MAX_ITEMS = 1000

ix.log.AddType("itemForge", function(client, action, uniqueID)
	return string.format("%s %s the forged item \"%s\".", client:Name(), action, uniqueID)
end)

-- Forged items are the same on every map. The backup is always the save before the last one
function PLUGIN:SaveItems()
	if (self.savedItems) then
		ix.data.Set(BACKUP_KEY, self.savedItems, false, true)
	end

	ix.data.Set(DATA_KEY, self.items, false, true)
	self.savedItems = table.Copy(self.items)
end

-- This is before the database connects, items on the map and in inventories would be lost if theirs didn't exist yet
function PLUGIN:InitializedPlugins()
	local items = ix.data.Get(DATA_KEY, nil, false, true)

	if (!istable(items)) then
		items = ix.data.Get(BACKUP_KEY, nil, false, true)

		if (istable(items)) then
			ErrorNoHalt("[Item Forge] The saved items could not be read, using the backup.\n")
		end
	end

	self.items = istable(items) and items or {}
	self.savedItems = table.Copy(self.items)

	for uniqueID, definition in pairs(self.items) do
		if (!self:RegisterItem(uniqueID, definition)) then
			ErrorNoHalt("[Item Forge] \"" .. uniqueID .. "\" is of a kind that doesn't exist here.\n")
		end
	end
end

local function SendItems(items, receivers)
	local data = util.Compress(util.TableToJSON(items))

	net.Start("ixItemForgeSync")
		net.WriteUInt(#data, 16)
		net.WriteData(data, #data)
	net.Send(receivers)
end

-- As many as fit in every message
function PLUGIN:SyncItems(client)
	local batch, size = {}, 0

	for uniqueID, definition in pairs(self.items) do
		local length = #util.TableToJSON(definition) + #uniqueID + 8

		if (size > 0 and size + length > self.maxNetSize) then
			SendItems(batch, client)
			batch, size = {}, 0
		end

		batch[uniqueID] = definition
		size = size + length
	end

	if (size > 0) then
		SendItems(batch, client)
	end
end

-- before they get their characters, the client has to know the items in their inventories
function PLUGIN:PlayerInitialSpawn(client)
	if (!client:IsBot()) then
		self:SyncItems(client)
	end
end

-- Whether any copies of it exist, also the ones of players who aren't here
local function HasCopies(uniqueID, callback)
	local query = mysql:Select("ix_items")
		query:Select("item_id")
		query:Where("unique_id", uniqueID)
		query:Limit(1)
		query:Callback(function(result)
			callback(istable(result) and #result > 0)
		end)
	query:Execute()
end

function PLUGIN:GetNewID(name)
	local id = self.prefix .. name:lower():gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", ""):sub(1, 40)

	-- nothing left of it, names don't have to be in latin letters
	if (id == self.prefix) then
		id = self.prefix .. "item"
	end

	local uniqueID, number = id, 2

	while (ix.item.list[uniqueID] or self.items[uniqueID]) do
		uniqueID = id .. "_" .. number
		number = number + 1
	end

	return uniqueID
end

function PLUGIN:SetItem(client, uniqueID, definition)
	local bNew = !self.items[uniqueID]

	self.items[uniqueID] = definition
	self:RegisterItem(uniqueID, definition)
	self:SaveItems()

	SendItems({[uniqueID] = definition}, player.GetHumans())

	net.Start("ixItemForgeSaved")
		net.WriteString(uniqueID)
	net.Send(client)

	client:NotifyLocalized("forgeSaved", definition.name)
	ix.log.Add(client, "itemForge", bNew and "made" or "changed", uniqueID)
end

local function HasLockedChanges(old, new)
	for _, field in ipairs(PLUGIN:GetFields(old.kind)) do
		if (field.locked and PLUGIN:GetValue(old, field) != PLUGIN:GetValue(new, field)) then
			return true
		end
	end

	return false
end

net.Receive("ixItemForgeSave", function(_, client)
	if (!PLUGIN:HasAccess(client) or (client.ixNextForge or 0) > CurTime()) then return end
	client.ixNextForge = CurTime() + 0.5

	local uniqueID = net.ReadString()
	local raw = util.Decompress(net.ReadData(net.ReadUInt(16)), 262144)
	local definition, phrase, field = PLUGIN:Sanitize(raw and util.JSONToTable(raw))

	if (!definition) then
		client:NotifyLocalized(phrase, field and L(field, client))
		return
	end

	-- it has to fit in one message to everyone else too
	if (#util.Compress(util.TableToJSON({[uniqueID] = definition})) > PLUGIN.maxNetSize) then
		client:NotifyLocalized("forgeTooBig")
		return
	end

	if (uniqueID == "") then
		if (table.Count(PLUGIN.items) >= MAX_ITEMS) then
			client:NotifyLocalized("forgeFull")
			return
		end

		PLUGIN:SetItem(client, PLUGIN:GetNewID(definition.name), definition)
		return
	end

	local old = PLUGIN.items[uniqueID]
	if (!old) then return end

	if (old.kind != definition.kind) then
		client:NotifyLocalized("forgeKindLocked")
		return
	end

	definition.archived = old.archived

	if (!HasLockedChanges(old, definition)) then
		PLUGIN:SetItem(client, uniqueID, definition)
		return
	end

	HasCopies(uniqueID, function(bCopies)
		-- someone else could have changed or deleted it in the meantime
		if (!IsValid(client) or PLUGIN.items[uniqueID] != old) then return end

		if (bCopies) then
			client:NotifyLocalized("forgeLocked")
			return
		end

		PLUGIN:SetItem(client, uniqueID, definition)
	end)
end)

function PLUGIN:GiveItem(client, uniqueID, amount)
	local character = client:GetCharacter()
	if (!character) then return end

	for _ = 1, amount do
		if (!character:GetInventory():Add(uniqueID)) then
			ix.item.Spawn(uniqueID, client)
		end
	end

	ix.log.Add(client, "itemForge", "spawned " .. amount .. " of", uniqueID)
end

-- Copies of archived items still work, there just won't be new ones
function PLUGIN:SetArchived(client, uniqueID, bArchived)
	local definition = table.Copy(self.items[uniqueID])
	definition.archived = bArchived or nil

	self:SetItem(client, uniqueID, definition)
end

function PLUGIN:DeleteItem(client, uniqueID)
	local definition = self.items[uniqueID]

	if (!definition.archived) then
		client:NotifyLocalized("forgeArchiveFirst")
		return
	end

	HasCopies(uniqueID, function(bCopies)
		if (!IsValid(client) or self.items[uniqueID] != definition) then return end

		if (bCopies) then
			client:NotifyLocalized("forgeHasCopies")
			return
		end

		self:UnregisterItem(uniqueID)
		self:SaveItems()

		net.Start("ixItemForgeRemove")
			net.WriteString(uniqueID)
		net.Broadcast()

		client:NotifyLocalized("forgeDeleted", definition.name)
		ix.log.Add(client, "itemForge", "deleted", uniqueID)
	end)
end

net.Receive("ixItemForgeAction", function(_, client)
	if (!PLUGIN:HasAccess(client) or (client.ixNextForge or 0) > CurTime()) then return end
	client.ixNextForge = CurTime() + 0.5

	local uniqueID = net.ReadString()
	local action = net.ReadUInt(2)
	local amount = math.Clamp(net.ReadUInt(8), 1, PLUGIN.maxGive)
	local definition = PLUGIN.items[uniqueID]

	if (!definition) then return end

	if (action == PLUGIN.ACTION_GIVE) then
		if (!definition.archived) then
			PLUGIN:GiveItem(client, uniqueID, amount)
		end
	elseif (action == PLUGIN.ACTION_DELETE) then
		PLUGIN:DeleteItem(client, uniqueID)
	else
		PLUGIN:SetArchived(client, uniqueID, action == PLUGIN.ACTION_ARCHIVE)
	end
end)
