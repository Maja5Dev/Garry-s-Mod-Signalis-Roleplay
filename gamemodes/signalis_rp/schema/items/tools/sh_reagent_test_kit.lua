
ITEM.name = "Reagent test kit"
ITEM.model = Model("models/signalis_rp/tuberack01.mdl")
ITEM.description = "A sample syringe and a strip of reagent papers. Tells you what's really inside a bottle of medicine."
ITEM.category = "Medical"
ITEM.price = 30

ITEM.weight = 0.2

-- how many tests one kit has
ITEM.maxUses = 5
-- seconds one test takes
ITEM.testTime = 4

function ITEM:GetDescription()
	if CLIENT then
		return L("testKitDesc", self:GetData("uses", self.maxUses), self.maxUses)
	end

	return self.description
end

-- every bottle in the inventory that has a label, see the medical item base
local function GetTestableItems(client)
	local items = {}

	for _, v in pairs(client:GetCharacter():GetInventory():GetItems()) do
		if v.labelable or v.testable then
			table.insert(items, v)
		end
	end

	table.sort(items, function(a, b) return a:GetName() < b:GetName() end)

	return items
end

ITEM.functions.Test = {
	name = "testKitTest",
	tip = "testKitTestTip",
	icon = "icon16/magnifier.png",
	isMulti = true,
	multiOptions = function(item, client)
		local options = {}

		for _, v in ipairs(GetTestableItems(client)) do
			table.insert(options, {name = v:GetName(), data = {id = v.id}})
		end

		return options
	end,
	OnRun = function(item, data)
		local client = item.player
		local target = data and ix.item.instances[data.id]

		-- clicking the menu itself sends no bottle
		if !target or !(target.labelable or target.testable) or target.invID != client:GetCharacter():GetInventory():GetID() then
			return false
		end

		client:SetAction("@testKitTesting", item.testTime, function()
			-- the kit or the bottle could be gone by now
			if !IsValid(client) or !ix.item.instances[item.id] or !ix.item.instances[target.id] then return end

			local contents = ix.item.list[target.uniqueID].name
			local label = target:GetData("label")

			if target.testable then
				client:NotifyLocalized(target:GetData("bad") and "testKitResultMethanol" or "testKitResultClean")
			elseif label == false then
				client:NotifyLocalized("testKitResultUnlabeled", contents)
			elseif label then
				client:NotifyLocalized("testKitResultMismatch", contents)
			else
				client:NotifyLocalized("testKitResultMatch", contents)
			end

			ix.log.AddRaw(client:Name() .. " tested " .. target:GetName() .. " (" .. target.uniqueID .. ") with a reagent test kit")

			local uses = item:GetData("uses", item.maxUses) - 1

			if uses <= 0 then
				item:Remove()
			else
				item:SetData("uses", uses)
			end
		end)

		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and IsValid(item.player) and #GetTestableItems(item.player) > 0
	end
}
