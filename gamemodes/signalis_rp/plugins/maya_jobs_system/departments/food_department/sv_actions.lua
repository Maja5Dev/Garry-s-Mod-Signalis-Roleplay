local PLUGIN = PLUGIN

-- What the buttons do. The electrical department's code checks who presses them and how far away they are.
local ELECTRICAL = ix.plugin.Get("electrical_department")

local SWITCH_SOUND = "buttons/lever7.wav"
local WATER_SOUND = "ambient/water/water_spray1.wav"
local CASH_SOUND = "buttons/button4.wav"
local CRATE_RADIUS = 96

local UNPACK_TIME = 3
local PACK_TIME = 3
local CLEAN_TIME = 8
local PLANT_TIME = 5
local WATER_TIME = 3
local TEND_TIME = 8
local HARVEST_TIME = 8
local RATION_TIME = 12

local MAX_PRICE = 200

ix.log.AddType("foodOrder", function(client, pallet)
	return string.format("%s ordered a pallet of %s.", client:Name(), pallet)
end)

ix.log.AddType("rationBuy", function(client, name, price)
	return string.format("%s bought %s for %s.", client:Name(), name, ix.currency.Get(price))
end)

ix.log.AddType("rationCollect", function(client, amount)
	return string.format("%s emptied a ration counter with %s in it.", client:Name(), ix.currency.Get(amount))
end)

-- Checked again when an action is done, the power can go out or the crate can be gone by then
local function HasPower(client, entity)
	if (!ELECTRICAL:IsPowered(entity)) then
		client:NotifyLocalized("powerNoPower")
		return false
	end

	return true
end

local function CanManage(client)
	if (!PLUGIN:CanManage(client)) then
		client:NotifyLocalized("foodNotManager")
		return false
	end

	return true
end

local terminal = {}

function terminal.order(client, entity, value)
	local pallet = PLUGIN.pallets[value]

	if (!pallet or !PLUGIN:IsUsedHere(pallet) or !CanManage(client) or !HasPower(client, entity)) then return end

	local supply = ix.plugin.Get("supply_department")
	local entry = supply and supply.entries["pallet_" .. value]

	-- With a Supply Department around this only asks them for it
	if (entry and supply:HandlesFood()) then
		if (supply:AddRequest(client, entry)) then
			entity:EmitSound(SWITCH_SOUND, 65)
		end

		return
	end

	if (PLUGIN:GetOrdersLeft() < 1) then
		client:NotifyLocalized("foodNoOrdersLeft")
		return
	elseif (#ents.FindByClass("ix_food_dropoff") == 0) then
		client:NotifyLocalized("foodNoDropoff")
		return
	end

	PLUGIN:AddOrder(value)
	entity:EmitSound(SWITCH_SOUND, 65)
	client:NotifyLocalized("foodOrdered", ix.config.Get("foodDeliveryTime"))
	ix.log.Add(client, "foodOrder", value)
end

local pallet = {}

function pallet.unpack(client, entity, value)
	local index = tonumber(value)
	local crate = index and entity.crates[index]

	if (!crate) then return end

	ELECTRICAL.DoTimed(client, entity, "foodActionUnpack", UNPACK_TIME, function()
		return table.HasValue(entity.crates, crate) -- someone else may be unpacking the same pallet
	end, function()
		-- Only what has to be kept cold went bad on the way
		local freshness = PLUGIN:GetItemKind(crate[1]) == "dry" and 100 or entity:GetFreshness()

		PLUGIN:SpawnCrate(client, crate[1], crate[2], freshness)
		table.RemoveByValue(entity.crates, crate)
		entity:SetCrates(entity.crates)

		if (#entity.crates == 0) then
			entity:Remove()
		end
	end)
end

local storage = {}

function storage.store(client, entity)
	local nearest, nearestDistance

	for _, crate in ipairs(ents.FindInSphere(entity:WorldSpaceCenter(), entity:BoundingRadius() + CRATE_RADIUS)) do
		if (crate:GetClass() == "ix_food_crate") then
			local distance = crate:GetPos():DistToSqr(client:GetPos())

			if (!nearest or distance < nearestDistance) then
				nearest, nearestDistance = crate, distance
			end
		end
	end

	if (nearest) then
		PLUGIN:StoreCrate(entity, nearest, client)
	else
		client:NotifyLocalized("foodNoCrate")
	end
end

function storage.pack(client, entity, value)
	ELECTRICAL.DoTimed(client, entity, "foodActionPack", PACK_TIME, function()
		return entity.stock[value] != nil
	end, function()
		local amount, freshness = PLUGIN:TakeFromStock(entity.stock, value, PLUGIN.crateSize)

		PLUGIN:SpawnCrate(client, value, amount, freshness)
		entity:SyncStock()
	end)
end

-- Kitchens hand out everything one by one, the big stores only what the department needs for itself
function storage.take(client, entity, value)
	if (!entity.stock[value] or !(entity.storageKind == "kitchen" or PLUGIN.supplies[value])) then return end

	if (!client:GetCharacter():GetInventory():Add(value)) then
		client:NotifyLocalized("noFit")
		return
	end

	PLUGIN:TakeFromStock(entity.stock, value, 1)
	entity:SyncStock()
end

function storage.clean(client, entity)
	ELECTRICAL.DoTimed(client, entity, "foodActionClean", CLEAN_TIME, function()
		return entity:GetRotten() > 0
	end, function()
		entity:SetRotten(0)
	end)
end

local tray = {}

local function IsGrowing(entity)
	return entity:GetCrop() != "" and entity:GetCondition() > 0
end

function tray.plant(client, entity, value)
	if (!PLUGIN.crops[value]) then return end

	ELECTRICAL.DoTimed(client, entity, "foodActionPlant", PLANT_TIME, function()
		return entity:GetCrop() == "" and ELECTRICAL.NeedItem(client, value) != false
	end, function()
		ELECTRICAL.NeedItem(client, value):Remove()

		entity:SetCrop(value)
		entity:SetGrowth(0)
		entity:SetCondition(100)
		entity:SetProblem(0)
	end)
end

-- The fullest can they have, or nothing
local function FindCan(client)
	local best

	for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
		if (item.uniqueID == "watering_can" and item:GetData("water", 0) > (best and best:GetData("water", 0) or 0)) then
			best = item
		end
	end

	return best
end

function tray.water(client, entity)
	ELECTRICAL.DoTimed(client, entity, "foodActionWater", WATER_TIME, function()
		if (entity:GetWater() >= 100) then
			return false
		elseif (!FindCan(client)) then
			client:NotifyLocalized("foodNeedWater")
			return false
		end

		return true
	end, function()
		local can = FindCan(client)
		local water = can:GetData("water", 0)
		local used = math.min(water, 100 - entity:GetWater())

		can:SetData("water", math.Round(water - used))
		entity:SetWater(entity:GetWater() + used)
		entity:EmitSound(WATER_SOUND, 60)
	end, true)
end

function tray.feed(client, entity)
	ELECTRICAL.DoTimed(client, entity, "foodActionFeed", WATER_TIME, function()
		return entity:GetNutrients() < 100 and ELECTRICAL.NeedItem(client, "plant_nutrients") != false
	end, function()
		ELECTRICAL.NeedItem(client, "plant_nutrients"):Remove()
		entity:SetNutrients(100)
	end, true)
end

function tray.tend(client, entity)
	local problem = entity:GetProblem()

	if (problem == 0) then return end

	ELECTRICAL.DoTimed(client, entity, "foodAction_" .. PLUGIN.problems[problem], TEND_TIME, function()
		return entity:GetProblem() == problem and IsGrowing(entity)
	end, function()
		entity:SetProblem(0)
	end, true)
end

function tray.harvest(client, entity)
	ELECTRICAL.DoTimed(client, entity, "foodActionHarvest", HARVEST_TIME, function()
		return IsGrowing(entity) and entity:GetGrowth() >= 100
	end, function()
		local seed = entity:GetCrop()
		local amount = PLUGIN:GetHarvest(PLUGIN:GetPlant(entity))

		PLUGIN:SpawnCrate(client, PLUGIN.crops[seed].item, amount, 100)
		entity:ClearPlant()

		-- Usually, but not always, there are seeds for the next one
		if (math.random() < 0.7 and !client:GetCharacter():GetInventory():Add(seed)) then
			ix.item.Spawn(seed, client:GetPos() + Vector(0, 0, 16))
		end
	end, true)
end

function tray.clear(client, entity)
	ELECTRICAL.DoTimed(client, entity, "foodActionClear", TEND_TIME, function()
		return entity:GetCrop() != ""
	end, function()
		entity:ClearPlant()
	end, true)
end

local packer = {store = storage.store}

function packer.make(client, entity, value)
	if (!PLUGIN.rations[value]) then return end

	local cost = PLUGIN:GetRationCost(value)

	ELECTRICAL.DoTimed(client, entity, "foodActionRations", RATION_TIME, function()
		if (entity:GetIngredients() < cost) then
			client:NotifyLocalized("foodNotEnough")
			return false
		end

		return HasPower(client, entity)
	end, function()
		local amount = math.min(PLUGIN.packBatch, math.floor(entity:GetIngredients() / cost))

		entity:SetIngredients(entity:GetIngredients() - amount * cost)
		PLUGIN:SpawnCrate(client, value, amount, 100)
	end)
end

local counter = {store = storage.store, pack = storage.pack}

function counter.buy(client, entity, value)
	local character = client:GetCharacter()
	local price = entity:GetPrice()

	if (!entity.stock[value] or !HasPower(client, entity)) then return end

	if (!character:HasMoney(price)) then
		client:NotifyLocalized("foodNeedMoney", ix.currency.Get(price))
		return
	elseif (!character:GetInventory():Add(value)) then
		client:NotifyLocalized("noFit")
		return
	end

	if (price > 0) then
		character:TakeMoney(price)
		entity:SetTill(entity:GetTill() + price)
	end

	PLUGIN:TakeFromStock(entity.stock, value, 1)
	entity:SyncStock()
	entity:EmitSound(CASH_SOUND, 60)

	ix.log.Add(client, "rationBuy", PLUGIN:GetItemName(value), price)
end

function counter.price(client, entity, value)
	if (!PLUGIN:CanManage(client)) then return end

	entity:SetPrice(math.Round(ELECTRICAL.ToNumber(value, 0, MAX_PRICE) or entity:GetPrice()))
end

function counter.collect(client, entity)
	local amount = entity:GetTill()

	if (amount <= 0 or !CanManage(client)) then return end

	entity:SetTill(0)
	client:GetCharacter():GiveMoney(amount)
	client:NotifyLocalized("foodCollected", ix.currency.Get(amount))
	ix.log.Add(client, "rationCollect", amount)
end

for class, actions in pairs({
	ix_food_terminal = terminal,
	ix_food_dropoff = {},
	ix_food_pallet = pallet,
	ix_food_shelf = storage,
	ix_food_fridge = storage,
	ix_food_freezer = storage,
	ix_food_kitchen = storage,
	ix_hydroponic_tray = tray,
	ix_ration_packer = packer,
	ix_ration_counter = counter
}) do
	ELECTRICAL.actions[class] = actions
end
