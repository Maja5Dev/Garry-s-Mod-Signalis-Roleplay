local PLUGIN = PLUGIN

PLUGIN.name = "Awards"
PLUGIN.author = "Maya"
PLUGIN.description = "Medals and ribbons that can be pinned on, everyone who looks at a player sees them. Admins hand them out with /GiveAward."

local MAX_REASON = 120

ix.util.Include("sv_plugin.lua")

ix.lang.AddTable("english", {
	awardPin = "Pin on",
	awardUnpin = "Take off",
	awardsWorn = "Wears: %s",
	awardsTooMany = "You can't wear more than %d awards.",
	awardGivenTo = "Awarded to %s.",
	awardGivenToReason = "Awarded to %s for %s",
	awardReceived = "You have been awarded the %s.",
	awardGiven = "You have awarded the %s to %s.",
	awardUnknown = "There is no such award. Choose one of these: %s",
	cmdGiveAward = "Give someone a medal or ribbon with their name on it, for example /GiveAward Anna bravery saving her squad."
})

ix.config.Add("awardsMaxWorn", 6, "How many medals and ribbons someone can wear at the same time.", nil, {
	data = {min = 1, max = 20},
	category = "Awards"
})

function PLUGIN:FindAward(text)
	local found

	text = text:lower()

	for uniqueID, item in SortedPairs(ix.item.list) do
		if (item.base != "base_awards") then continue end

		if (uniqueID == text or uniqueID:gsub("^%a+_", "") == text) then
			return item
		elseif (!found and item.name:lower():find(text, 1, true)) then
			found = item
		end
	end

	return found
end

function PLUGIN:GetAwardList()
	local names = {}

	for uniqueID, item in SortedPairs(ix.item.list) do
		if (item.base == "base_awards") then
			names[#names + 1] = (uniqueID:gsub("^%a+_", ""))
		end
	end

	return table.concat(names, ", ")
end

ix.command.Add("GiveAward", {
	description = "@cmdGiveAward",
	adminOnly = true,
	arguments = {ix.type.player, ix.type.string, ix.type.text},
	OnRun = function(self, client, target, award, reason)
		local character = target:GetCharacter()
		local item = PLUGIN:FindAward(award)

		if (!item) then
			return "@awardUnknown", PLUGIN:GetAwardList()
		elseif (!character) then
			return "@charNoExist"
		end

		local data = {awardedTo = character:GetName()}
		reason = reason:Trim():utf8sub(1, MAX_REASON)

		if (reason != "") then
			data.reason = reason
		end

		if (!character:GetInventory():Add(item.uniqueID, 1, data)) then
			return "@noFit"
		end

		target:NotifyLocalized("awardReceived", item.name)
		ix.log.Add(client, "giveAward", target, item.name, reason)

		return "@awardGiven", item.name, target:Name()
	end
})

if (CLIENT) then
	function PLUGIN:PopulateCharacterInfo(client, character, tooltip)
		local names = {}

		for _, uniqueID in ipairs(client:GetNetVar("awards", {})) do
			local item = ix.item.list[uniqueID]

			if (item) then
				names[#names + 1] = item.name
			end
		end

		if (#names == 0) then return end

		local row = tooltip:AddRow("awards")
		row:SetText(L("awardsWorn", table.concat(names, ", ")))
		row:SizeToContents()
	end
end
