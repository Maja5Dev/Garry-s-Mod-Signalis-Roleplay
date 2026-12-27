ITEM.name = "Writing Base"
ITEM.model = Model("models/props_c17/paper01.mdl")
ITEM.description = "Something that can be written on."
ITEM.width = 1
ITEM.height = 1
ITEM.business = true
ITEM.bAllowMultiCharacterInteraction = true
ITEM.category = "Documents"

ITEM.weight = 0.1

ITEM.maxPages = 3
ITEM.startFromPage0 = false

ITEM.canChangeTitle = false

-- Most of the writing logic lives in the writing plugin, which loads after the schema.
local function Writing()
	return ix.plugin.list["writing"]
end

function ITEM:GetName()
    if self:GetData("title", nil) then return self:GetData("title", nil) end

	return (CLIENT and L(self.name) or self.name)
end

function ITEM:SetTitle(item, text)
    item.name = text
    item:SetData("title", text)
end

ITEM.functions.SetTitle = {
	OnRun = function(item)
		if !Writing():HasWritingTool(item.player) then
			item.player:NotifyLocalized("writingNoTool")
			return false
		end

		netstream.Start(item.player, "ixEditTitlePaper", item:GetID())
		return false
	end,
	OnCanRun = function(item)
		-- Blank documents can be renamed by anyone, written ones only by their owner and staff
		return item.canChangeTitle and Writing():CanEditDocument(item.player, item)
	end
}

function ITEM:GetDescription()
	local written = Writing():GetWrittenPages(self)

	local description = (written == 0)
		and string.format(self.description, "it hasn't been written on")
		or string.format(self.description, "it has been written on")

	-- Pre-written books are what they are, the page count is only interesting for things you write on yourself
	if !self.pages and self.maxPages > 1 then
		if written > 0 then
			description = description .. "\n" .. written .. "/" .. self.maxPages .. " pages have been written on."
		else
			description = description .. "\nHas " .. self.maxPages .. " pages."
		end
	end

	return description
end

-- The text is saved by the writing plugin, the item's data only keeps who wrote it and how many pages are written.
function ITEM:SetPages(pages, ownerID)
	Writing():SavePages(self, pages)
	self:SetData("owner", ownerID or 0)
end

function ITEM:OnInstanced(invID, x, y, item)
	-- The database can give a new item the ID of a deleted one, so clear any text left behind by that.
	-- Not if text was already saved for it, Helix runs the give callback before this.
	if !Writing().pagesCache[self:GetID()] then
		Writing():DeletePages(self:GetID())
	end

	Writing():DeleteInk(self:GetID())
end

function ITEM:OnRemoved()
	Writing():DeletePages(self:GetID())
	Writing():DeleteInk(self:GetID())
end

ITEM.functions.View = {
	OnRun = function(item)
		Writing():OpenDocument(item.player, item, false)
		return false
	end,
	OnCanRun = function(item)
		return Writing():GetWrittenPages(item) > 0 or item:GetData("owner", 0) != 0
	end
}

ITEM.functions.Edit = {
	OnRun = function(item)
		if !Writing():HasWritingTool(item.player) then
			item.player:NotifyLocalized("writingNoTool")
			return false
		end

		Writing():OpenDocument(item.player, item, true)
		return false
	end,
	OnCanRun = function(item)
		return Writing():CanEditDocument(item.player, item)
	end
}

-- Anyone can do this to any document they can get to, the writing can't be seen without an examiner.
ITEM.functions.InkWrite = {
	name = "Write in fluorescent ink",
	OnRun = function(item)
		Writing():OpenInkEditor(item.player, item)
		return false
	end,
	OnCanRun = function(item)
		return Writing():HasInkTool(item.player)
	end
}

ITEM.functions.take.OnCanRun = function(item)
	local owner = item:GetData("owner", 0)
	return IsValid(item.entity) and (owner == 0 or owner == item.player:GetCharacter():GetID())
end
