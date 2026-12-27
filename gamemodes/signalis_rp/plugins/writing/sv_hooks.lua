
local PLUGIN = PLUGIN

PLUGIN.pagesCache = PLUGIN.pagesCache or {}

-- The text of documents is kept in its own table instead of the item's data. Item data is sent to the client with every
-- inventory sync, and a few long documents in one inventory would go over the net message limit.
function PLUGIN:OnLoadDatabaseTables()
	local query = mysql:Create("ix_writing_pages")
		query:Create("item_id", "INT(11) UNSIGNED NOT NULL")
		query:Create("pages", "MEDIUMTEXT NOT NULL")
		query:PrimaryKey("item_id")
	query:Execute()

	query = mysql:Create("ix_writing_ink")
		query:Create("item_id", "INT(11) UNSIGNED NOT NULL")
		query:Create("pages", "MEDIUMTEXT NOT NULL")
		query:PrimaryKey("item_id")
	query:Execute()
end

function PLUGIN:OnWipeTables()
	local query = mysql:Drop("ix_writing_pages")
	query:Execute()

	query = mysql:Drop("ix_writing_ink")
	query:Execute()
end

function PLUGIN:SavePages(item, pages, callback)
	local id = item:GetID()

	self.pagesCache[id] = table.Copy(pages)
	item:SetData("writtenPages", self:CountWrittenPages(pages))

	mysql:RawQuery(string.format("REPLACE INTO ix_writing_pages (item_id, pages) VALUES (%d, '%s')",
		id, mysql:Escape(self:EncodePages(pages))), callback)
end

function PLUGIN:DeletePages(itemID)
	self.pagesCache[itemID] = nil

	local query = mysql:Delete("ix_writing_pages")
		query:Where("item_id", itemID)
	query:Execute()
end

-- Gives the pages to the callback, saved ones are loaded from the database the first time.
function PLUGIN:LoadPages(item, callback)
	local id = item:GetID()

	if (self.pagesCache[id]) then
		callback(table.Copy(self.pagesCache[id]))
		return
	end

	-- Documents written before the text had its own table still keep it in their data, so it's moved over.
	local oldPages = item.data and item.data.pages

	if (istable(oldPages)) then
		if (item.pages and item:GetData("owner", 0) == 0) then
			-- Only a copy of a pre-written book's own text, nothing worth keeping.
			item:SetData("pages", nil)
		else
			-- Encoding and decoding fixes up page numbers that were saved as strings.
			local pages = self:DecodePages(self:EncodePages(oldPages))

			self:SavePages(item, pages, function()
				item:SetData("pages", nil) -- Only once it's safely in the new table.
			end)

			callback(table.Copy(pages))
			return
		end
	end

	local query = mysql:Select("ix_writing_pages")
		query:Select("pages")
		query:Where("item_id", id)
		query:Callback(function(result)
			local pages

			if (istable(result) and result[1]) then
				pages = self:DecodePages(result[1].pages)
			else
				pages = table.Copy(item.pages or {}) -- Never written on, blank or a pre-written book.
			end

			-- Something could have been saved while this was loading, that's newer than what the database had.
			self.pagesCache[id] = self.pagesCache[id] or pages
			callback(table.Copy(self.pagesCache[id]))
		end)
	query:Execute()
end

function PLUGIN:OpenDocument(client, item, bEditable)
	self:LoadPages(item, function(pages)
		if (IsValid(client)) then
			netstream.Start(client, "ixViewPaper", item.maxPages, item.startFromPage0, item.backgroundPhoto, item:GetID(), pages, bEditable and 1 or 0)
		end
	end)
end

-- Documents can be written on in your inventory, or on the ground when you're standing next to them.
function PLUGIN:CanReachDocument(client, item)
	local character = client:GetCharacter()

	if (character and character:GetInventory():GetItemByID(item:GetID())) then
		return true
	end

	local entity = item:GetEntity()

	return IsValid(entity) and client:GetPos():DistToSqr(entity:GetPos()) <= self.reachDistance ^ 2
end

-- Moves the text of documents from before the text had its own table, so it stops being sent with inventory syncs.
local function MoveOldPages(item)
	if (item.base == "base_writing" and item.data and item.data.pages) then
		PLUGIN:LoadPages(item, function() end)
	end
end

function PLUGIN:PlayerLoadedCharacter(client, character)
	for _, item in pairs(character:GetInventory():GetItems()) do
		MoveOldPages(item)
	end
end

function PLUGIN:OnSavedItemLoaded(items)
	for _, item in pairs(items) do
		MoveOldPages(item)
	end
end

-- Pens and pencils are too thin to aim at reliably on the floor, give them a bigger box to pick them up with.
-- The physics object is left alone, so they still lie flat.
function PLUGIN:OnItemSpawned(entity)
	local itemID = entity:GetItemID()

	if (table.HasValue(self.writingTools, itemID) or table.HasValue(self.inkTools, itemID)) then
		entity:SetSolid(SOLID_BBOX)
		entity:SetCollisionBounds(Vector(-5, -5, -5), Vector(5, 5, 5))
	end
end

netstream.Hook("ixWritingEdit", function(client, itemID, pages)
	local character = client:GetCharacter()
	local item = ix.item.instances[itemID]

	if (!character or !item or item.base != "base_writing" or !istable(pages)) then
		return
	end

	if (!PLUGIN:CanReachDocument(client, item) or !PLUGIN:CanEditDocument(client, item)) then
		client:NotifyLocalized("writingNotAllowed")
		return
	end

	if (!PLUGIN:HasWritingTool(client)) then
		client:NotifyLocalized("writingNoTool")
		return
	end

	PLUGIN:LoadPages(item, function(oldPages)
		-- Pre-written books can have more pages than maxPages.
		local lastPage = math.max(item.maxPages, table.maxn(oldPages))
		local newPages = {}

		for k, v in pairs(pages) do
			local page = tonumber(k)

			if (!page) then
				continue
			end

			if (!isstring(v) and oldPages[page] != nil) then
				newPages[page] = oldPages[page] -- Pre-written pages aren't plain text, the editor leaves them alone.
			elseif (isstring(v) and page >= 1 and page <= lastPage and page == math.floor(page)) then
				newPages[page] = utf8.force(v:sub(1, PLUGIN.maxLength))
			end
		end

		if (!PLUGIN:IsDocumentSmallEnough(newPages)) then
			client:NotifyLocalized("writingTooLong")
			return
		end

		-- Staff fixing someone's writing doesn't take the document away from them.
		local owner = item:GetData("owner", 0)

		if (owner == 0 or PLUGIN:CountWrittenPages(oldPages) == 0) then
			owner = character:GetID()
		end

		item:SetPages(newPages, owner)
	end)
end)

netstream.Hook("ixWritingSetTitle", function(client, itemID, text)
	local character = client:GetCharacter()
	local item = ix.item.instances[itemID]

	if (!character or !item or item.base != "base_writing" or !item.canChangeTitle or !isstring(text)) then
		return
	end

	if (!PLUGIN:CanReachDocument(client, item) or !PLUGIN:CanEditDocument(client, item)) then
		client:NotifyLocalized("writingNotAllowed")
		return
	end

	if (!PLUGIN:HasWritingTool(client)) then
		client:NotifyLocalized("writingNoTool")
		return
	end

	text = utf8.force(text):gsub("\n", " "):Trim():utf8sub(1, PLUGIN.maxTitleLength)

	if (text != "") then
		item:SetTitle(item, text)
	end
end)


-- cards
-- what the edit window can change, with the same maximum lengths
local cardFields = {
	name = 20,
	issued = 18
}

netstream.Hook("ixCardSet", function(client, itemID, dataName, text)
	local character = client:GetCharacter()
	local item = ix.item.instances[itemID]

	if (!cardFields[dataName] or !isstring(text)) then return end

	if (character and item and item.base == "base_id_cards") then
		local charId = item:GetData("charId", nil)
		local charName = item:GetData("name", nil)

        if (charId and charId == character:GetID())
        || (!charId and charName and charName == character:GetName())
		|| client:IsAdmin()
        || client:IsUserGroup("operator")
        || client:IsUserGroup("moderator")
        || client:IsUserGroup("gamemaster")
        then
            item:SetData(dataName, string.Trim(utf8.force(text)):utf8sub(1, cardFields[dataName]))
			item:SetData("charId", charId)
        end
	end
end)
