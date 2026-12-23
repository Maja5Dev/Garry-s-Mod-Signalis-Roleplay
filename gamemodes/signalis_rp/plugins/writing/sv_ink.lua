
local PLUGIN = PLUGIN

PLUGIN.inkCache = PLUGIN.inkCache or {}

-- Fluorescent ink is kept apart from the normal text and out of the item's data, which clients can read. Nothing about
-- it is sent to a client unless they put the document under an examiner.

function PLUGIN:SaveInk(item, pages)
	local id = item:GetID()

	self.inkCache[id] = table.Copy(pages)

	mysql:RawQuery(string.format("REPLACE INTO ix_writing_ink (item_id, pages) VALUES (%d, '%s')",
		id, mysql:Escape(self:EncodePages(pages))))
end

function PLUGIN:DeleteInk(itemID)
	self.inkCache[itemID] = nil

	local query = mysql:Delete("ix_writing_ink")
		query:Where("item_id", itemID)
	query:Execute()
end

function PLUGIN:LoadInk(item, callback)
	local id = item:GetID()

	if (self.inkCache[id]) then
		callback(table.Copy(self.inkCache[id]))
		return
	end

	local query = mysql:Select("ix_writing_ink")
		query:Select("pages")
		query:Where("item_id", id)
		query:Callback(function(result)
			local pages = {}

			if (istable(result) and result[1]) then
				pages = self:DecodePages(result[1].pages)
			end

			-- Something could have been saved while this was loading, that's newer than what the database had.
			self.inkCache[id] = self.inkCache[id] or pages
			callback(table.Copy(self.inkCache[id]))
		end)
	query:Execute()
end

-- The editor always opens empty, because whoever is writing can't see the ink that's already there either.
function PLUGIN:OpenInkEditor(client, item)
	self:LoadPages(item, function(pages)
		if (IsValid(client)) then
			-- Pre-written books can have more pages than maxPages.
			netstream.Start(client, "ixWritingInkOpen", item:GetID(), math.max(item.maxPages, table.maxn(pages)))
		end
	end)
end

-- Unlike normal writing this can go on anyone's document, and is added to the ink that's already there.
netstream.Hook("ixWritingInk", function(client, itemID, pages)
	local character = client:GetCharacter()
	local item = ix.item.instances[itemID]

	if (!character or !item or item.base != "base_writing" or !istable(pages)) then
		return
	end

	if (!PLUGIN:CanReachDocument(client, item)) then
		client:NotifyLocalized("writingNotAllowed")
		return
	end

	if (!PLUGIN:HasInkTool(client)) then
		client:NotifyLocalized("writingNoInkTool")
		return
	end

	PLUGIN:LoadPages(item, function(textPages)
		PLUGIN:LoadInk(item, function(inkPages)
			local lastPage = math.max(item.maxPages, table.maxn(textPages))
			local bWritten = false

			for page = 1, lastPage do
				local text = pages[page]

				if (!isstring(text) or text:Trim() == "") then
					continue
				end

				text = utf8.force(text:sub(1, PLUGIN.maxLength))

				if (inkPages[page]) then
					text = inkPages[page] .. "\n" .. text
				end

				if (#text > PLUGIN.maxLength) then
					if (IsValid(client)) then
						client:NotifyLocalized("writingInkNoRoom", page)
					end

					return
				end

				inkPages[page] = text
				bWritten = true
			end

			-- The document could have been destroyed while its text was loading.
			if (!bWritten or ix.item.instances[itemID] != item) then
				return
			end

			if (!PLUGIN:IsDocumentSmallEnough(inkPages, PLUGIN.maxInkSize)) then
				if (IsValid(client)) then
					client:NotifyLocalized("writingInkTooLong")
				end

				return
			end

			PLUGIN:SaveInk(item, inkPages)

			if (IsValid(client)) then
				client:NotifyLocalized("writingInkDone")
				ix.log.AddRaw(client:Name() .. " wrote on " .. item:GetName() .. " (#" .. itemID .. ") with fluorescent ink")
			end
		end)
	end)
end)

local function IsNearExaminer(client, examiner)
	return IsValid(examiner) and examiner:GetClass() == "ix_writing_examiner"
		and client:GetPos():DistToSqr(examiner:GetPos()) <= PLUGIN.examinerRange ^ 2
end

function PLUGIN:OpenExaminer(client, examiner)
	if (IsNearExaminer(client, examiner)) then
		netstream.Start(client, "ixWritingOpenExaminer", examiner)
	end
end

netstream.Hook("ixWritingExamine", function(client, examiner, itemID)
	local character = client:GetCharacter()

	if (!character) then
		return
	end

	if (!IsNearExaminer(client, examiner)) then
		client:NotifyLocalized("examinerTooFar")
		return
	end

	local item = character:GetInventory():GetItemByID(tonumber(itemID) or 0)

	if (!item or item.base != "base_writing") then
		return
	end

	PLUGIN:LoadPages(item, function(pages)
		PLUGIN:LoadInk(item, function(inkPages)
			if (!IsValid(client)) then
				return
			end

			if (table.IsEmpty(inkPages)) then
				client:NotifyLocalized("examinerNothing")
				return
			end

			netstream.Start(client, "ixViewPaper", item.maxPages, item.startFromPage0, item.backgroundPhoto, item:GetID(),
				pages, 0, inkPages)
		end)
	end)
end)
