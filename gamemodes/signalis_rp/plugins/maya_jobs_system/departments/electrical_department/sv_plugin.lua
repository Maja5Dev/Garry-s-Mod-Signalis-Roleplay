local PLUGIN = PLUGIN

util.AddNetworkString("ixElectricalOpen")
util.AddNetworkString("ixElectricalAction")

local TICK = 1
local OVERVOLTAGE_WEAR = 3
local ALARM_SOUND = "ambient/alarms/klaxon1.wav"
local ALARM_DELAY = 5
local SPARK_SOUND = "ambient/energy/spark%d.wav"

local LIGHT_INPUTS = {
	light = {"TurnOn", "TurnOff"},
	light_spot = {"TurnOn", "TurnOff"},
	light_dynamic = {"TurnOn", "TurnOff"},
	env_projectedtexture = {"TurnOn", "TurnOff"},
	point_spotlight = {"LightOn", "LightOff"}
}

-- The entities of this plugin, in the order they were placed. Machines from other plugins are only part of the grid
-- through their wires.
PLUGIN.nodes = PLUGIN.nodes or {}

ix.log.AddType("electricalAction", function(client, action, name)
	return string.format("%s used \"%s\" on %s.", client:Name(), action, name)
end)

function PLUGIN:AddNode(entity)
	self.nodes[#self.nodes + 1] = entity
end

-- Numbers new entities, so alerts and wire lists say which one they mean until someone gives it a better name.
function PLUGIN:GetNewName(entity)
	local highest = 0

	for _, other in ipairs(ents.FindByClass(entity:GetClass())) do
		highest = math.max(highest, tonumber(other:GetLabel():match("(%d+)$")) or 0)
	end

	return entity.PrintName .. " " .. highest + 1
end

function PLUGIN:EntityRemoved(entity)
	if (entity.bElectricalSaved) then
		table.RemoveByValue(self.nodes, entity)

		if (entity.powerKind == "junction") then
			self:SetMapLights(entity, true)
		end
	end

	if (self:IsConnectable(entity)) then
		self:RemoveWiresOf(entity)
	end
end

function PLUGIN:PhysgunDrop(client, entity)
	local physics = entity:GetPhysicsObject()

	if (entity.bElectricalSaved and !entity.bMovable and IsValid(physics)) then
		physics:EnableMotion(false)
	end

	if (self:IsConnectable(entity)) then
		self:SyncWiresOf(entity)
	end
end

function PLUGIN:Spark(position)
	local effect = EffectData()
	effect:SetOrigin(position)
	effect:SetMagnitude(2)
	effect:SetScale(1)
	effect:SetRadius(3)
	util.Effect("Sparks", effect)

	sound.Play(string.format(SPARK_SOUND, math.random(1, 6)), position, 70)
end

function PLUGIN:SetMapLights(junction, bOn)
	local radius = junction:GetLightRadius()

	if (radius <= 0) then return end

	for class, inputs in pairs(LIGHT_INPUTS) do
		for _, light in ipairs(ents.FindByClass(class)) do
			if (light:GetPos():DistToSqr(junction:GetPos()) <= radius * radius) then
				light:Fire(bOn and inputs[1] or inputs[2])
			end
		end
	end
end

function PLUGIN:SetPowered(entity, bPowered)
	if (entity:GetNetVar("powered") == bPowered) then return end

	entity:SetNetVar("powered", bPowered)

	if (entity.powerKind == "junction") then
		self:SetMapLights(entity, bPowered)
	end

	hook.Run("EntityPowerChanged", entity, bPowered != false)
end

-- How many people are around to fix things
function PLUGIN:GetWorkerCount()
	local count = 0

	for _, client in ipairs(player.GetAll()) do
		local character = client:GetCharacter()

		if (character and self:GetDepartment(character) == self.department) then
			count = count + 1
		end
	end

	return count
end

function PLUGIN:UpdateReactor(entity, seconds, bWorked)
	local reactor = {
		enabled = entity:GetEnabled(),
		controlRods = entity:GetControlRods(),
		coolant = entity:GetCoolant(),
		temperature = entity:GetTemperature(),
		condition = entity:GetCondition(),
		fuel = {}
	}

	for i = 1, self.rodSlots do
		reactor.fuel[i] = entity:GetFuel(i)
	end

	local result = self:StepReactor(reactor, seconds, ix.config.Get("electricalReactorOutput"),
		bWorked and ix.config.Get("electricalFuelTime") * 60 or 0)

	entity:SetEnabled(reactor.enabled)
	entity:SetTemperature(reactor.temperature)
	entity:SetCondition(reactor.condition)
	entity:SetOutput(reactor.output)

	for i = 1, self.rodSlots do
		if (entity:GetFuel(i) >= 0) then
			entity:SetFuel(i, reactor.fuel[i])
		end
	end

	if (result == "scram") then
		self:Spark(entity:WorldSpaceCenter())
		self:Alert("powerAlertScram", self:GetNodeName(entity))
	elseif (result == "fuel") then
		self:Alert("powerAlertNoFuel", self:GetNodeName(entity))
	end

	if (reactor.enabled and reactor.temperature > self.alarmTemperature and (entity.nextAlarm or 0) < CurTime()) then
		entity.nextAlarm = CurTime() + ALARM_DELAY
		entity:EmitSound(ALARM_SOUND, 85)
	end

	return reactor.output
end

function PLUGIN:UpdateBattery(entity, seconds, bWorked)
	local condition = entity:GetCondition()

	if (!bWorked or !entity:GetEnabled() or condition <= 0) then return end

	local newCondition = math.max(0, condition - ix.config.Get("electricalBatteryWear") * seconds / 3600)
	entity:SetCondition(newCondition)

	if (condition >= self.batteryMinCondition and newCondition < self.batteryMinCondition) then
		self:Spark(entity:WorldSpaceCenter())
		self:Alert("powerAlertBattery", self:GetNodeName(entity))
	end
end

-- Turns the entities and wires into the plain tables that SolveGrid works with.
function PLUGIN:BuildGrid(seconds, bWorked)
	local nodes, byEntity, wires = {}, {}, {}

	local function Add(entity, node)
		node.entity = entity
		node.order = #nodes + 1
		nodes[node.order] = node
		byEntity[entity] = node
	end

	for _, entity in ipairs(self.nodes) do
		if (!IsValid(entity)) then continue end

		if (entity.powerKind == "reactor") then
			Add(entity, {kind = "reactor", conducts = true, output = self:UpdateReactor(entity, seconds, bWorked)})
		elseif (entity.powerKind == "battery") then
			self:UpdateBattery(entity, seconds, bWorked)

			Add(entity, {
				kind = "battery",
				conducts = true,
				bWorks = entity:GetEnabled() and entity:GetCondition() >= self.batteryMinCondition,
				bRecharging = entity.bRecharging,
				charge = entity:GetCharge(),
				capacity = ix.config.Get("electricalBatteryCapacity") * entity:GetCondition() / 100
			})
		elseif (entity.powerKind == "junction") then
			Add(entity, {
				kind = "junction",
				conducts = entity:GetEnabled() and entity:GetFault() == self.FAULT_NONE,
				priority = entity:GetPriority(),
				demand = entity.powerDemand + (entity:GetLightRadius() > 0 and self.junctionLightDemand or 0)
			})
		elseif (entity.bNeedsWire or self:HasWires(entity)) then
			Add(entity, {kind = "consumer", demand = entity.powerDemand})
		end
	end

	for _, wire in pairs(self.wires) do
		if (!IsValid(wire.a) or !IsValid(wire.b)) then continue end

		for _, entity in ipairs({wire.a, wire.b}) do
			if (!byEntity[entity]) then
				Add(entity, {kind = "consumer", demand = entity.powerDemand or self.machines[entity:GetClass()]})
			end
		end

		if (!wire.broken) then
			wires[#wires + 1] = {byEntity[wire.a], byEntity[wire.b]}
		end
	end

	return nodes, wires, byEntity
end

function PLUGIN:BreakJunction(junction, fault)
	junction:SetFault(fault)

	self:Spark(junction:WorldSpaceCenter())
	self:Alert("powerAlertFault" .. fault, self:GetNodeName(junction))
end

-- One roll for the whole facility, so a bigger map doesn't mean more broken boxes.
local function ShouldBreak(seconds, minutes, multiplier)
	return minutes > 0 and math.random() < seconds / (minutes * 60) * multiplier
end

function PLUGIN:UpdateFaults(nodes, byEntity, seconds)
	local junctions, wires = {}, {}
	local bOvervoltage = false

	for _, node in ipairs(nodes) do
		if (node.kind == "junction" and node.powered) then
			junctions[#junctions + 1] = node.entity
			bOvervoltage = bOvervoltage or node.bOvervoltage
		end
	end

	for id, wire in pairs(self.wires) do
		local a, b = byEntity[wire.a], byEntity[wire.b]

		if (!wire.broken and a and b and a.live and b.live) then
			wires[#wires + 1] = id
		end
	end

	local multiplier = bOvervoltage and OVERVOLTAGE_WEAR or 1

	if (#junctions > 0 and ShouldBreak(seconds, ix.config.Get("electricalJunctionFaultTime"), multiplier)) then
		self:BreakJunction(junctions[math.random(#junctions)], math.random(self.FAULT_FUSE, self.FAULT_LOOSE))
	end

	if (#wires > 0 and ShouldBreak(seconds, ix.config.Get("electricalWireFaultTime"), multiplier)) then
		self:BreakWire(wires[math.random(#wires)])
	end
end

function PLUGIN:UpdateGrid(seconds)
	local bWorked = self:GetWorkerCount() >= ix.config.Get("electricalMinWorkers")
	local nodes, wires, byEntity = self:BuildGrid(seconds, bWorked)

	self.supply, self.demand = self:SolveGrid(nodes, wires, seconds)

	for _, node in ipairs(nodes) do
		local entity = node.entity
		entity.bPowerLive = node.live

		if (node.kind == "reactor") then
			entity:SetDemand(self.demand)
			entity:SetOvervoltage(node.bOvervoltage)
		elseif (node.kind == "battery") then
			if (node.bRecharging and !entity.bRecharging and entity:GetCharge() > 0) then
				self:Alert("powerAlertEmpty", self:GetNodeName(entity))
			end

			entity.bRecharging = node.bRecharging
			entity:SetCharge(node.charge)
			entity:SetFlow(node.flow)
		elseif (node.kind == "junction") then
			entity:SetLoad(node.load)
			self:SetPowered(entity, node.powered)
		elseif (node.kind == "consumer") then
			self:SetPowered(entity, node.powered)
		end
	end

	for _, node in ipairs(nodes) do
		if (node.kind == "junction" and node.load > self.junctionCapacity) then
			self:BreakJunction(node.entity, self.FAULT_TRIPPED)
		end
	end

	if (bWorked) then
		self:UpdateFaults(nodes, byEntity, seconds)
	end
end

timer.Create("ixElectricalGrid", TICK, 0, function()
	if (PLUGIN.bLoaded) then
		PLUGIN:UpdateGrid(TICK)
	end
end)

-- Laying wires and dead machines both have to catch the use key before the entity itself does. Helix and the engine can
-- both call this for one press, and the engine repeats it for as long as the key is held.
function PLUGIN:PlayerUse(client, entity)
	if (!self:IsConnectable(entity)) then return end

	if (self:IsCarryingWire(client)) then
		if ((client.ixNextElectricalUse or 0) < CurTime()) then
			client.ixNextElectricalUse = CurTime() + 1
			self:FinishWire(client, entity)
		end

		return false
	elseif ((client.ixNextElectricalUse or 0) > CurTime()) then
		return false
	end

	if ((!entity.powerKind or entity.powerKind == "terminal") and !self:IsPowered(entity)) then
		client.ixNextElectricalUse = CurTime() + 1
		client:NotifyLocalized("powerNoPower")

		return false
	end
end

function PLUGIN:OpenPanel(client, entity)
	if (!self:IsElectrician(client) and !(entity.CanOperate and entity:CanOperate(client))) then
		client:NotifyLocalized(entity.refusePhrase or "powerNotElectrician")
		return
	end

	net.Start("ixElectricalOpen")
		net.WriteEntity(entity)
	net.Send(client)
end

function PLUGIN:SaveData()
	-- Saving before everything is loaded would overwrite it with nothing
	if (!self.bLoaded) then return end

	local data = {entities = {}, wires = self:GetWireData(), messages = self.messages}

	for _, entity in ipairs(self.nodes) do
		if (!IsValid(entity)) then continue end

		data.entities[#data.entities + 1] = {
			class = entity:GetClass(),
			model = entity:GetModel(),
			pos = entity:GetPos(),
			angles = entity:GetAngles(),
			values = entity:GetSavedValues()
		}
	end

	self:SetData(data)
end

function PLUGIN:LoadData()
	local data = self:GetData({})

	self.bLoaded = false
	self.messages = data.messages or {}
	self:ClearWires()

	for _, info in ipairs(data.entities or {}) do
		local entity = ents.Create(info.class)

		if (!IsValid(entity)) then continue end

		entity.savedModel = info.model
		entity:SetPos(info.pos)
		entity:SetAngles(info.angles)
		entity:Spawn()
		entity:LoadSavedValues(info.values)
	end
end

-- Wires can end at machines from other plugins, which are only sure to exist after everyone's LoadData.
function PLUGIN:PostLoadData()
	self:LoadWireData(self:GetData({}).wires or {})
	self.bLoaded = true
end
