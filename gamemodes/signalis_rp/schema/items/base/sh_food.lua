
ITEM.name = "Food Base"
ITEM.model = "models/eternalis/items/rations/ration_c.mdl"
ITEM.width = 1
ITEM.height = 1
ITEM.category = "Consumables"
ITEM.description = "Base food item"

ITEM.addHunger = 0
ITEM.addThirst = 0
ITEM.addHealth = 0
ITEM.addStamina = 0
ITEM.eatSound = nil
ITEM.sliceableInto = nil
ITEM.eatMessage = nil

-- has to be opened before it can be eaten, with a can opener, a knife or bare hands
ITEM.sealedCan = false
-- item that is left over after eating it
ITEM.emptyItem = nil

ix.lang.AddTable("english", {
	canOpen = "Open",
	canOpening = "Opening the tin...",
	canCut = "You cut yourself on the edge of the tin.",
	canReasonCut = "You cut yourself on a tin"
})

-- time in seconds, cut: chance to cut yourself
local OPENER = {time = 2, cut = 0}
local KNIFE = {time = 5, cut = 0.15}
local HANDS = {time = 10, cut = 0.4}

local function GetOpeningMethod(client)
	local inventory = client:GetCharacter():GetInventory()
	local opener = ix.condition and ix.condition.FindItem(inventory, "can_opener") or !ix.condition and inventory:HasItem("can_opener")

	if opener then
		return OPENER, opener
	end

	for _, v in pairs(inventory:GetItems()) do
		if v.canSlice then
			return KNIFE
		end
	end

	return HANDS
end

ITEM.functions.Open = {
	name = "canOpen",
	icon = "icon16/lock_open.png",
	OnRun = function(item)
		local client = item.player
		local character, inventoryID = client:GetCharacter(), item.invID
		local method, opener = GetOpeningMethod(client)

		client:SetAction("@canOpening", method.time, function()
			-- it could be gone by now
			if !client:Alive() or IsValid(client.ixRagdoll) or client:GetCharacter() != character
				or !ix.item.instances[item.id] or item.invID != inventoryID or item:GetData("opened") then
				return
			end

			item:SetData("opened", true)
			client:EmitSound("physics/metal/metal_box_impact_soft2.wav", 55, 130)

			if opener and ix.condition and ix.item.instances[opener.id] then
				ix.condition.WearTool(opener)
			end

			if math.random() < method.cut then
				client:NotifyLocalized("canCut")

				if client.GiveHealthStatus and ix.config.Get("AdvancedHealingSystemEnabled", true) then
					client:GiveHealthStatus("lacerations", 300, nil, nil, {"canReasonCut"})
				end
			end
		end)

		return false
	end,
	OnCanRun = function(item)
		return item.sealedCan == true and !item:GetData("opened") and !IsValid(item.entity) and IsValid(item.player)
	end
}

ITEM.functions.Eat = {
	OnRun = function(itemTable)
		local hunger = itemTable:GetData("addHunger", itemTable.addHunger)
		local thirst = itemTable:GetData("addThirst", itemTable.addThirst)
		local addStamina = itemTable:GetData("addStamina", itemTable.addStamina)
		local eatSound = itemTable:GetData("eatSound", itemTable.eatSound)
		local eatMessage = itemTable:GetData("eatMessage", itemTable.eatMessage)

		local client = itemTable.player

		if ix.config.Get("hungerThirstSystemEnabled", true) then
			if client.hunger / client:GetMaxHunger() > 0.9 then
				client:NotifyLocalized("You are too full to eat.")
				return false
			end

			client:AddHunger(hunger)
			client:AddThirst(thirst)
		end

		client:RestoreStamina(addStamina)

		if eatSound then
			client:EmitSound(eatSound)
		end

		if eatMessage then
			client:ChatPrint(eatMessage)
		end

		client:SetHealth(math.Clamp(client:Health() + itemTable.addHealth, 0, client:GetMaxHealth()))

		if itemTable.emptyItem and !client:GetCharacter():GetInventory():Add(itemTable.emptyItem) then
			-- no space left, so it falls on the floor
			ix.item.Spawn(itemTable.emptyItem, client)
		end

		return true
	end,
	OnCanRun = function(itemTable)
		return !itemTable.sealedCan or itemTable:GetData("opened") == true
	end
}

ITEM.functions.Slice = {
	OnRun = function(item)
		local ply = item.player

		if (IsValid(ply)) then
			local character = ply:GetCharacter()
			if not character then return false end
			local inventory = ply:GetCharacter():GetInventory()
			if not inventory then return false end
			local items = inventory:GetItems()
			if not items then return false end
	
			for _, v in pairs(items) do
				if (v.id != item.id and v.canSlice) then
					local sliceableInto = item:GetData("sliceableInto", item.sliceableInto)
					local breadSlice = inventory:Add(sliceableInto[1])
	
					if (breadSlice) then
						for i=1, sliceableInto[2] - 1 do
							-- no space left, so it falls on the floor
							if (!inventory:Add(sliceableInto[1])) then
								ix.item.Spawn(sliceableInto[1], ply)
							end
						end
						return true
					end

					ply:NotifyLocalized("noFit")
					return false
				end
			end
		end
	
		ply:NotifyLocalized("noSlicingItems")
		return false
	end,
	OnCanRun = function(item)
		local sliceableInto = item:GetData("sliceableInto", item.sliceableInto)
		return istable(sliceableInto)
	end
}
