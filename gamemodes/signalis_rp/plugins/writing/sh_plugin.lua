local PLUGIN = PLUGIN

PLUGIN.name = "Writing"
PLUGIN.description = "Adds purchasable items which players can write/edit."
PLUGIN.author = "`impulse, Maya"
PLUGIN.maxLength = 1024 -- characters per page
PLUGIN.maxTitleLength = 32

-- A whole document is sent in one net message when it's opened, and those can't be bigger than 64KB.
PLUGIN.maxDocumentSize = 48000

-- Having any of these in your inventory lets you write.
PLUGIN.writingTools = {"pen", "pencil"}

-- Having any of these lets you write in fluorescent ink, which is only visible under an examiner.
PLUGIN.inkTools = {"fluorescent_pen"}

-- Sent in the same message as the text when a document is examined, so both have to fit in 64KB together.
PLUGIN.maxInkSize = 12000

PLUGIN.examinerModel = "models/signalis_rp/fluorescence_examiner.mdl"
PLUGIN.examinerRange = 96

-- How close you have to be to a dropped document to write on it.
PLUGIN.reachDistance = 128

PLUGIN.photocopierModel = "models/signalis/furniture/sig_photocopier.mdl"
PLUGIN.photocopierRange = 96

ix.util.Include("sv_hooks.lua")
ix.util.Include("sv_photocopier.lua")
ix.util.Include("sv_ink.lua")
ix.util.Include("cl_hooks.lua")

function PLUGIN:IsPageWritten(page)
	return (isstring(page) and page:Trim() != "") or istable(page)
end

function PLUGIN:CountWrittenPages(pages)
	local count = 0

	for _, v in pairs(pages or {}) do
		if (self:IsPageWritten(v)) then
			count = count + 1
		end
	end

	return count
end

-- Clients don't get the text of a document until they open it, so the number of written pages is kept in the item's data.
function PLUGIN:GetWrittenPages(item)
	local count = item:GetData("writtenPages")

	if (count) then
		return count
	end

	-- Documents written before the text got its own table, and pre-written books.
	return self:CountWrittenPages(item:GetData("pages") or item.pages)
end

-- Blank documents can be written on by anyone, written ones only by whoever wrote them, and staff.
function PLUGIN:CanEditDocument(client, item)
	if (client:IsStaff() or self:GetWrittenPages(item) == 0) then
		return true
	end

	local character = client:GetCharacter()

	return character != nil and item:GetData("owner", 0) == character:GetID()
end

local function HasAnyItem(client, items)
	local character = client:GetCharacter()

	if (!character) then
		return false
	end

	local inventory = character:GetInventory()

	for _, uniqueID in ipairs(items) do
		if (inventory:HasItem(uniqueID)) then
			return true
		end
	end

	return false
end

function PLUGIN:HasWritingTool(client)
	return HasAnyItem(client, self.writingTools)
end

function PLUGIN:HasInkTool(client)
	return HasAnyItem(client, self.inkTools)
end

-- Page numbers are saved as strings so the JSON stays an object even when a page is skipped. Blank pages aren't kept.
function PLUGIN:EncodePages(pages)
	local data = {}

	for k, v in pairs(pages) do
		if (self:IsPageWritten(v)) then
			data[tostring(k)] = v
		end
	end

	return util.TableToJSON(data)
end

function PLUGIN:DecodePages(text)
	local pages = {}

	for k, v in pairs(util.JSONToTable(text or "") or {}) do
		local page = tonumber(k)

		if (page) then
			pages[page] = v
		end
	end

	return pages
end

function PLUGIN:IsDocumentSmallEnough(pages, maxSize)
	return #self:EncodePages(pages) <= (maxSize or self.maxDocumentSize)
end
