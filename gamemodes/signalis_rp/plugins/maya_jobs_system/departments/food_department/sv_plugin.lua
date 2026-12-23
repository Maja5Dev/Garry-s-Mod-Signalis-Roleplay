local PLUGIN = PLUGIN

local TICK = 5
local STORE_DELAY = 5 -- seconds before a crate that was just packed or refused can be put away by bumping into storage
local DROPOFF_RADIUS = 48
local DELIVERY_SOUND = "ambient/alarms/warningbell1.wav"

PLUGIN.entities = PLUGIN.entities or {}
PLUGIN.orders = PLUGIN.orders or {}
PLUGIN.ordered = PLUGIN.ordered or {day = "", count = 0}

local function GetElectrical()
	return ix.plugin.Get("electrical_department")
end

function PLUGIN:AddEntity(entity)
	self.entities[#self.entities + 1] = entity
end

function PLUGIN:EntityRemoved(entity)
	if (entity.bFoodEntity) then
		table.RemoveByValue(self.entities, entity)
	end
end

-- Shows up on the department's communication terminals
function PLUGIN:Alert(phrase, ...)
	GetElectrical():AddMessage({to = self.department, phrase = phrase, arguments = {...}})
end

function PLUGIN:GetWorkerCount()
	local count = 0

	for _, client in ipairs(player.GetAll()) do
		local character = client:GetCharacter()

		if (character and GetElectrical():GetDepartment(character) == self.department) then
			count = count + 1
		end
	end

	return count
end

function PLUGIN:SpawnCrate(client, uniqueID, amount, freshness)
	local crate = ents.Create("ix_food_crate")
	crate:Spawn()
	crate:SetItem(uniqueID)
	crate:SetAmount(amount)
	crate:SetFreshness(freshness)
	crate:SetPos(client:GetItemDropPos(crate))
	crate.nextStore = CurTime() + STORE_DELAY

	return crate
end

-- Puts as much of a crate as possible into an entity. The client is only told what went wrong.
function PLUGIN:StoreCrate(entity, crate, client)
	local uniqueID = crate:GetItem()
	local amount, phrase

	if (!self:IsUsedHere(entity)) then
		phrase = "foodWrongFacility"
	elseif (crate:GetFreshness() <= 0) then
		phrase = "foodCrateSpoiled"
	else
		amount, phrase = entity:GetRoomFor(uniqueID)
		amount = math.min(amount, crate:GetAmount())
	end

	if (phrase or amount < 1) then
		crate.nextStore = CurTime() + STORE_DELAY

		if (IsValid(client)) then
			client:NotifyLocalized(phrase or "foodFull")
		end

		return false
	end

	entity:StoreItems(uniqueID, amount, crate:GetFreshness())
	entity:EmitSound("eternalis/items/interact/item_put.wav", 65)

	if (amount >= crate:GetAmount()) then
		crate:Remove()
	else
		crate:SetAmount(crate:GetAmount() - amount)
		crate.nextStore = CurTime() + STORE_DELAY
	end

	return true
end

-- Orders

function PLUGIN:GetOrdersLeft()
	local day = os.date("%Y%m%d")

	if (self.ordered.day != day) then
		self.ordered = {day = day, count = 0}
	end

	return math.max(0, ix.config.Get("foodDailyPallets") - self.ordered.count)
end

-- What Supply orders is paid from its own budget and doesn't count towards the daily pallets
function PLUGIN:AddOrder(id, bSupply)
	if (!bSupply) then
		self:GetOrdersLeft()
		self.ordered.count = self.ordered.count + 1
	end

	self.orders[#self.orders + 1] = {id = id, left = ix.config.Get("foodDeliveryTime") * 60, bSupply = bSupply}
	self:SyncOrders()
end

function PLUGIN:SyncOrders()
	local info = {left = self:GetOrdersLeft(), orders = {}}
	local parts = {info.left}

	for i, order in ipairs(self.orders) do
		info.orders[i] = {order.id, math.ceil(math.max(0, order.left) / 60)}
		parts[#parts + 1] = order.id .. info.orders[i][2]
	end

	-- Tables are always sent, even when nothing in them is new
	local text = table.concat(parts, " ")

	if (self.sentOrders != text) then
		self.sentOrders = text
		SetNetVar("foodOrders", info)
	end
end

function PLUGIN:FindFreeDropoff()
	for _, dropoff in ipairs(ents.FindByClass("ix_food_dropoff")) do
		local bFree = true

		for _, entity in ipairs(ents.FindInSphere(dropoff:GetPos(), DROPOFF_RADIUS)) do
			bFree = bFree and entity:GetClass() != "ix_food_pallet"
		end

		if (bFree) then
			return dropoff
		end
	end
end

function PLUGIN:Deliver(id, dropoff)
	local pallet = ents.Create("ix_food_pallet")
	pallet:SetAngles(Angle(0, dropoff:GetAngles().y, 0))
	pallet:Spawn()
	pallet:SetPos(dropoff:GetPos() + Vector(0, 0, dropoff:OBBMaxs().z - pallet:OBBMins().z))
	pallet:SetCrates(table.Copy(self.pallets[id].crates))
	pallet:EmitSound(DELIVERY_SOUND, 75)

	self:Alert("foodAlertDelivered", GetElectrical():GetNodeName(dropoff))
end

-- Oldest first, so a full delivery point doesn't hold back the order that came before the others
function PLUGIN:UpdateOrders(seconds)
	local remaining = {}

	for _, order in ipairs(self.orders) do
		order.left = order.left - seconds

		local dropoff = order.left <= 0 and self:FindFreeDropoff()

		if (dropoff) then
			self:Deliver(order.id, dropoff)

			if (order.bSupply) then
				local supply = ix.plugin.Get("supply_department")

				supply:Alert(supply.department, "supplyAlertPallet", GetElectrical():GetNodeName(dropoff))
			end

			continue
		elseif (order.left <= 0 and !order.bWaiting) then
			order.bWaiting = true
			self:Alert("foodAlertNoRoom")
		end

		remaining[#remaining + 1] = order
	end

	self.orders = remaining
	self:SyncOrders()
end

-- Plants and spoiling

function PLUGIN:UpdateStorage(entity, seconds, spoilSeconds)
	local rotten = self:StepStock(entity.stock, entity.storageKind, GetElectrical():IsPowered(entity), seconds, spoilSeconds)

	if (rotten > 0) then
		entity:SetRotten(entity:GetRotten() + rotten)
		self:Alert("foodAlertRotten", GetElectrical():GetNodeName(entity))
	end

	entity:SyncStock()
end

local PLANT_ALERTS = {dead = "foodAlertDead", dry = "foodAlertDry", ripe = "foodAlertRipe"}

function PLUGIN:GetPlant(tray)
	return {
		crop = tray:GetCrop(),
		growth = tray:GetGrowth(),
		water = tray:GetWater(),
		nutrients = tray:GetNutrients(),
		health = tray:GetCondition(),
		problem = tray:GetProblem()
	}
end

function PLUGIN:UpdateTray(tray, seconds, times)
	local plant = self:GetPlant(tray)
	local result = self:StepPlant(plant, seconds, times, GetElectrical():IsPowered(tray), self:GetTemperature())

	tray:SetGrowth(plant.growth)
	tray:SetWater(plant.water)
	tray:SetNutrients(plant.nutrients)
	tray:SetCondition(plant.health)

	if (result) then
		self:Alert(PLANT_ALERTS[result], GetElectrical():GetNodeName(tray))
	end
end

-- One roll for the whole facility, so more trays don't mean more work for each of them
function PLUGIN:UpdateProblems(trays, seconds)
	local minutes = ix.config.Get("hydroponicsProblemTime")
	local growing = {}

	for _, tray in ipairs(trays) do
		if (tray:GetCrop() != "" and tray:GetCondition() > 0 and tray:GetProblem() == 0) then
			growing[#growing + 1] = tray
		end
	end

	if (minutes <= 0 or #growing == 0 or math.random() >= seconds / (minutes * 60)) then return end

	local tray = growing[math.random(#growing)]
	local problem = math.random(#self.problems)

	tray:SetProblem(problem)
	self:Alert("foodAlert_" .. self.problems[problem], GetElectrical():GetNodeName(tray))
end

function PLUGIN:UpdateFood(seconds)
	self:UpdateOrders(seconds)

	-- Nothing should rot or wither because everyone went to bed
	if (self:GetWorkerCount() < ix.config.Get("foodMinWorkers")) then return end

	local spoilSeconds = ix.config.Get("foodSpoilTime") * 60
	local bHydroponics = self:IsHydroponics()
	local trays = {}

	for _, entity in ipairs(self.entities) do
		if (!IsValid(entity)) then continue end

		if (entity.stock) then
			self:UpdateStorage(entity, seconds, spoilSeconds)
		elseif (entity:GetClass() == "ix_food_crate") then
			entity:SetFreshness(self:Spoil(entity:GetItem(), entity:GetFreshness(), nil, false, seconds, spoilSeconds))
		elseif (entity:GetClass() == "ix_food_pallet") then
			entity:SetFreshness(math.max(0, entity:GetFreshness() - 100 * seconds / spoilSeconds))
		elseif (entity:GetClass() == "ix_hydroponic_tray" and bHydroponics) then
			trays[#trays + 1] = entity
		end
	end

	local times = {
		grow = ix.config.Get("hydroponicsGrowTime") * 60,
		water = ix.config.Get("hydroponicsWaterTime") * 60,
		nutrients = ix.config.Get("hydroponicsNutrientTime") * 60,
		death = ix.config.Get("hydroponicsDeathTime") * 60
	}

	for _, tray in ipairs(trays) do
		self:UpdateTray(tray, seconds, times)
	end

	self:UpdateProblems(trays, seconds)
end

timer.Create("ixFoodDepartment", TICK, 0, function()
	if (PLUGIN.bLoaded) then
		PLUGIN:UpdateFood(TICK)
	end
end)

-- Watering cans are filled at sinks and showers, or anywhere on maps that don't have any
local WATER_CLASSES = {ix_water_sink = true, ix_water_shower = true}
local WATER_DISTANCE = 96

function PLUGIN:FillCan(client, item)
	local maintenance = ix.plugin.Get("maintenance_department")
	local bFound = client:WaterLevel() > 0

	if (!bFound) then
		local bAny = false

		for class in pairs(WATER_CLASSES) do
			for _, entity in ipairs(ents.FindByClass(class)) do
				bAny = true
				bFound = bFound or entity:GetPos():DistToSqr(client:GetPos()) <= WATER_DISTANCE * WATER_DISTANCE
			end
		end

		if (bAny and !bFound) then
			client:NotifyLocalized("foodCanNoTap")
			return
		elseif (bAny and maintenance and !maintenance:HasWater()) then
			client:NotifyLocalized("maintNoWater")
			return
		end
	end

	item:SetData("water", self.canSize)
	client:EmitSound("ambient/water/water_spray1.wav", 60)
	client:NotifyLocalized("foodCanFilled")
end

function PLUGIN:BuildTerminalReport(department, report)
	if (department != self.department) then return end

	local function Add(phrase, arguments, bAlert)
		report[#report + 1] = {phrase = phrase, arguments = arguments, bAlert = bAlert}
	end

	report[#report + 1] = {phrase = "foodReport", bTitle = true}
	Add("foodReportOrders", {#self.orders, self:GetOrdersLeft()})

	for _, entity in ipairs(self.entities) do
		if (!IsValid(entity) or !self:IsUsedHere(entity)) then continue end

		local name = GetElectrical():GetNodeName(entity)

		if (entity.stock) then
			Add("foodReportStorage", {name, self:GetStockCount(entity.stock), entity:GetCapacity()})

			if (entity:GetRotten() > 0) then
				Add("foodAlertRotten", {name}, true)
			end
		elseif (entity:GetClass() == "ix_hydroponic_tray" and entity:GetCrop() != "") then
			local problem = self.problems[entity:GetProblem()]

			if (entity:GetCondition() <= 0) then
				Add("foodAlertDead", {name}, true)
			elseif (problem) then
				Add("foodAlert_" .. problem, {name}, true)
			elseif (entity:GetWater() <= 0) then
				Add("foodAlertDry", {name}, true)
			else
				Add("foodReportPlant", {name, self:GetItemName(self.crops[entity:GetCrop()].item),
					math.floor(entity:GetGrowth())})
			end
		end
	end
end

-- The entities themselves are saved by the electrical department
function PLUGIN:SaveData()
	if (!self.bLoaded) then return end

	self:SetData({orders = self.orders, ordered = self.ordered})
end

function PLUGIN:LoadData()
	local data = self:GetData({})

	self.bLoaded = false
	self.orders = {}
	self.ordered = data.ordered or {day = "", count = 0}

	for _, order in ipairs(data.orders or {}) do
		if (self.pallets[order.id]) then
			self.orders[#self.orders + 1] = order
		end
	end
end

function PLUGIN:PostLoadData()
	self.bLoaded = true
end
