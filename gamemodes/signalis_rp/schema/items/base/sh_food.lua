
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

-- cooked meals are hot at first, eating them hot gives back warmth and this much sanity
ITEM.hotMeal = false
ITEM.hotSanity = 0
-- medicament of the advanced healing system that eating it counts as, for mushrooms and spoiled food
ITEM.substance = nil

-- entities it can be heated up again at
local HEATERS = {"et_cooker", "ix_station_microwave"}
local HEATER_DISTANCE = 128 * 128

function ITEM:OnInstanced()
	if self.hotMeal and !self:GetData("cooked") then
		self:SetData("cooked", os.time())
	end
end

function ITEM:IsHot()
	return self.hotMeal == true and os.time() - self:GetData("cooked", 0) < ix.config.Get("mealHotTime", 10) * 60
end

function ITEM:GetDescription()
	local description = L(self.description or "noDesc")

	-- item tables in menus don't have an ID, only real items can be hot
	if CLIENT and self.hotMeal and (self.id or 0) != 0 then
		return description .. " " .. L(self:IsHot() and "mealHot" or "mealCold")
	end

	return description
end

local function IsNearHeater(client)
	for _, class in ipairs(HEATERS) do
		for _, v in ipairs(ents.FindByClass(class)) do
			if client:GetPos():DistToSqr(v:GetPos()) < HEATER_DISTANCE then
				return true
			end
		end
	end

	return false
end

ITEM.functions.Reheat = {
	name = "mealReheat",
	icon = "icon16/weather_sun.png",
	OnRun = function(item)
		local client = item.player
		local inventoryID = item.invID

		client:SetAction("@mealReheating", 4, function()
			-- it could be gone by now
			if !IsValid(client) or !client:Alive() or !ix.item.instances[item.id] or item.invID != inventoryID or !IsNearHeater(client) then return end

			item:SetData("cooked", os.time())
			client:EmitSound("buttons/bell1.wav", 55, 120)
		end)

		return false
	end,
	OnCanRun = function(item)
		return item.hotMeal == true and !IsValid(item.entity) and IsValid(item.player) and !item:IsHot() and IsNearHeater(item.player)
	end
}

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

		if itemTable:IsHot() then
			if client.AddSanity then
				client:AddSanity(itemTable.hotSanity)
			end

			local character = client:GetCharacter()

			if character.GetWarmth and ix.config.Get("warmthEnabled", false) then
				character:SetWarmth(math.min(character:GetWarmth() + ix.config.Get("mealWarmth", 25), 100))
			end

			client:NotifyLocalized("mealAteHot")
		end

		if itemTable.substance and client.KAHS_UseHealingItem and ix.config.Get("AdvancedHealingSystemEnabled", true) then
			client:KAHS_UseHealingItem(client, itemTable.uniqueID, itemTable.substance)
		end

		if itemTable.OnEaten then
			itemTable:OnEaten(client)
		end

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
