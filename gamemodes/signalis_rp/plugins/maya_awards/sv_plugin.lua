local PLUGIN = PLUGIN

ix.log.AddType("giveAward", function(client, target, award, reason)
	return string.format("%s awarded the %s to %s: %s", client:Name(), award, target:Name(), reason)
end)

function PLUGIN:GetWornAwards(character)
	local items = {}

	for _, item in pairs(character:GetInventory():GetItems()) do
		if (item.base == "base_awards" and item:GetData("pinned")) then
			items[#items + 1] = item
		end
	end

	-- always in the same order, medals come before ribbons
	table.sort(items, function(a, b)
		return a.uniqueID < b.uniqueID
	end)

	return items
end

-- Others can't see what's in an inventory, so they are told what is worn
function PLUGIN:UpdateAwards(client)
	local character = client:GetCharacter()
	local awards = {}

	for _, item in ipairs(character and self:GetWornAwards(character) or {}) do
		awards[#awards + 1] = item.uniqueID
	end

	client:SetNetVar("awards", #awards > 0 and awards or nil)
end

function PLUGIN:PinAward(client, item)
	local limit = ix.config.Get("awardsMaxWorn", 6)

	if (#self:GetWornAwards(client:GetCharacter()) >= limit) then
		client:NotifyLocalized("awardsTooMany", limit)
		return
	end

	item:SetData("pinned", true)
	self:UpdateAwards(client)
end

function PLUGIN:UnpinAward(client, item)
	item:SetData("pinned", nil)
	self:UpdateAwards(client)
end

function PLUGIN:PlayerLoadedCharacter(client)
	self:UpdateAwards(client)
end

-- Dropped, given away or taken from a corpse
function PLUGIN:OnItemTransferred(item, old, new)
	if (item.base != "base_awards" or !item:GetData("pinned") or old.owner == new.owner) then return end

	item:SetData("pinned", nil)

	local character = ix.char.loaded[old.owner]
	local client = character and character:GetPlayer()

	if (IsValid(client) and client:GetCharacter() == character) then
		self:UpdateAwards(client)
	end
end
