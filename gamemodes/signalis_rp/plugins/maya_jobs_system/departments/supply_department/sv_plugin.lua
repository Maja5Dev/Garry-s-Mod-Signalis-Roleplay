local PLUGIN = PLUGIN

local TICK = 5
local SLOT_SPACING = 0.47 -- where the four crates on a delivery point stand, compared to its size
local SLOT_HEIGHT = 20
local SLOT_RADIUS = 16
local DELIVERY_SOUND = "ambient/alarms/warningbell1.wav"

PLUGIN.requests = PLUGIN.requests or {} -- {id, entry, department, name}, oldest first
PLUGIN.orders = PLUGIN.orders or {} -- {entry, department, left}, oldest first
PLUGIN.budget = PLUGIN.budget or {day = "", spent = 0}
PLUGIN.lastID = PLUGIN.lastID or 0

local function GetElectrical()
	return ix.plugin.Get("electrical_department")
end

-- Shows up on the communication terminals of a department. Goods that nobody asked for have no department.
function PLUGIN:Alert(department, phrase, ...)
	if (SH_DEPARTMENTS[department]) then
		GetElectrical():AddMessage({to = department, phrase = phrase, arguments = {...}})
	end
end

function PLUGIN:HasWorkers()
	for _, client in ipairs(player.GetAll()) do
		if (self:GetDepartmentOf(client) == self.department) then
			return true
		end
	end

	return false
end

-- Budget

function PLUGIN:GetBudgetLeft()
	local day = os.date("%Y%m%d")

	if (self.budget.day != day) then
		self.budget = {day = day, spent = 0}
	end

	return math.max(0, ix.config.Get("supplyDailyBudget") - self.budget.spent)
end

-- Requests

function PLUGIN:CountRequests(department)
	local count = 0

	for _, request in ipairs(self.requests) do
		if (request.department == department) then
			count = count + 1
		end
	end

	return count
end

-- Returns whether it was added. The client is told either way.
function PLUGIN:AddRequest(client, entry)
	local department = self:GetDepartmentOf(client) or ""

	if (self:CountRequests(department) >= self.maxRequests) then
		client:NotifyLocalized("supplyTooManyRequests")
		return false
	end

	self.lastID = self.lastID + 1
	self.requests[#self.requests + 1] = {
		id = self.lastID,
		entry = entry.id,
		department = department,
		name = client:GetCharacter():GetName()
	}

	self:Alert(self.department, "supplyAlertRequest", self:GetDepartmentName(department) or client:GetCharacter():GetName(),
		entry.name)
	self:SyncInfo()

	client:NotifyLocalized("supplyRequested", entry.name)
	ix.log.Add(client, "supplyRequest", entry.name)

	return true
end

function PLUGIN:FindRequest(id)
	for i, request in ipairs(self.requests) do
		if (request.id == id) then
			return request, i
		end
	end
end

-- Orders

-- Pays for something and puts it on the way. Returns a phrase that says why not if that's impossible.
function PLUGIN:PlaceOrder(entry, department)
	if (!self:IsAvailable(entry)) then
		return "supplyNotAvailable"
	elseif (entry.cost > self:GetBudgetLeft()) then
		return "supplyNoBudget"
	elseif (#ents.FindByClass(entry.pallet and "ix_food_dropoff" or "ix_supply_dropoff") == 0) then
		return "supplyNoDropoff"
	end

	self.budget.spent = self.budget.spent + entry.cost

	if (entry.pallet) then
		ix.plugin.Get("food_department"):AddOrder(entry.pallet, true)
	else
		self.orders[#self.orders + 1] = {
			entry = entry.id,
			department = department,
			left = ix.config.Get("supplyDeliveryTime") * 60
		}
	end

	self:SyncInfo()
end

-- Everything the windows show. Tables are always sent, even when nothing in them is new, so that's checked first.
function PLUGIN:SyncInfo()
	local info = {
		left = self:GetBudgetLeft(),
		bFood = self:HandlesFood(),
		requests = {},
		orders = {}
	}

	for i, request in ipairs(self.requests) do
		info.requests[i] = {request.id, request.entry, request.department, request.name}
	end

	for i, order in ipairs(self.orders) do
		info.orders[i] = {order.entry, math.ceil(math.max(0, order.left) / 60), order.department}
	end

	local text = util.TableToJSON(info)

	if (self.sentInfo != text) then
		self.sentInfo = text
		SetNetVar("supplyInfo", info)
	end
end

-- Deliveries

-- A delivery point has room for four crates. Returns the position of a free spot and the delivery point.
function PLUGIN:FindFreeSpot()
	for _, dropoff in ipairs(ents.FindByClass("ix_supply_dropoff")) do
		local size, center = dropoff:OBBMaxs() - dropoff:OBBCenter(), dropoff:OBBCenter()

		for i = 0, 3 do
			local spot = dropoff:LocalToWorld(Vector(
				center.x + (i % 2 == 0 and -1 or 1) * size.x * SLOT_SPACING,
				center.y + (i < 2 and -1 or 1) * size.y * SLOT_SPACING,
				dropoff:OBBMaxs().z))
			local bFree = true

			for _, entity in ipairs(ents.FindInSphere(spot + Vector(0, 0, SLOT_HEIGHT), SLOT_RADIUS)) do
				bFree = bFree and entity:GetClass() != "ix_supply_crate" and !entity:IsPlayer()
			end

			if (bFree) then
				return spot, dropoff
			end
		end
	end
end

function PLUGIN:Deliver(order, spot, dropoff)
	local entry = self.entries[order.entry]

	local crate = ents.Create("ix_supply_crate")
	crate:SetAngles(Angle(0, dropoff:GetAngles().y, 0))
	crate:Spawn()
	crate:SetPos(spot - Vector(0, 0, crate:OBBMins().z))
	crate:SetEntry(entry.id)
	crate:SetDepartment(order.department)
	crate:SetContents(table.Copy(entry.items))
	crate:EmitSound(DELIVERY_SOUND, 75)

	self:Alert(self.department, "supplyAlertDelivered", entry.name, GetElectrical():GetNodeName(dropoff))

	if (order.department != self.department) then
		self:Alert(order.department, "supplyAlertArrived", entry.name)
	end
end

function PLUGIN:UpdateOrders(seconds)
	local remaining = {}

	for _, order in ipairs(self.orders) do
		order.left = order.left - seconds

		if (order.left <= 0) then
			local spot, dropoff = self:FindFreeSpot()

			if (spot) then
				self:Deliver(order, spot, dropoff)
				continue
			elseif (!order.bWaiting) then
				order.bWaiting = true
				self:Alert(self.department, "supplyAlertNoRoom")
			end
		end

		remaining[#remaining + 1] = order
	end

	self.orders = remaining
	self:SyncInfo()
end

timer.Create("ixSupplyDepartment", TICK, 0, function()
	if (PLUGIN.bLoaded) then
		PLUGIN:UpdateOrders(TICK)
	end
end)

function PLUGIN:BuildTerminalReport(department, report)
	local requests, orders = 0, 0
	local bSupply = department == self.department

	for _, request in ipairs(self.requests) do
		requests = requests + ((bSupply or request.department == department) and 1 or 0)
	end

	for _, order in ipairs(self.orders) do
		orders = orders + ((bSupply or order.department == department) and 1 or 0)
	end

	-- Other departments only see it while they are waiting for something
	if (!bSupply and requests + orders == 0) then return end

	report[#report + 1] = {phrase = "supplyReport", bTitle = true}
	report[#report + 1] = {phrase = "supplyReportOrders", arguments = {requests, orders}}

	if (bSupply) then
		report[#report + 1] = {phrase = "supplyReportBudget", arguments = {self:GetBudgetLeft()}}
	end
end

-- The entities themselves are saved by the electrical department
function PLUGIN:SaveData()
	if (!self.bLoaded) then return end

	self:SetData({requests = self.requests, orders = self.orders, budget = self.budget, lastID = self.lastID})
end

function PLUGIN:LoadData()
	local data = self:GetData({})

	-- Goods may have been removed from the catalogue since
	local function Filter(list)
		local known = {}

		for _, info in ipairs(list or {}) do
			if (self.entries[info.entry]) then
				known[#known + 1] = info
			end
		end

		return known
	end

	self.bLoaded = false
	self.requests = Filter(data.requests)
	self.orders = Filter(data.orders)
	self.budget = data.budget or {day = "", spent = 0}
	self.lastID = data.lastID or 0
end

function PLUGIN:PostLoadData()
	self.bLoaded = true
end
