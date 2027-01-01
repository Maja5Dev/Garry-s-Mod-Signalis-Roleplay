local PLUGIN = PLUGIN

util.AddNetworkString("ixElectricalOpen")
util.AddNetworkString("ixElectricalAction")

local TICK = 1
local OVERVOLTAGE_WEAR = 3
local REACTOR_ALARM_LEVEL = 100
local SPARK_SOUND = "ambient/energy/spark%d.wav"
local EXPLOSION_SOUND = "ambient/explosions/explode_1.wav"
local EXPLOSION_RADIUS, EXPLOSION_DAMAGE = 500, 250
local RADIATION_RADIUS, RADIATION_DAMAGE = 900, 30
local FIRES, FIRE_TIME = 6, 45
local EXPLOSION_ALARM_TIME = 120

local LIGHT_INPUTS = {
	light = {"TurnOn", "TurnOff"},
	light_spot = {"TurnOn", "TurnOff"},
	light_dynamic = {"TurnOn", "TurnOff"},
	env_projectedtexture = {"TurnOn", "TurnOff"},
	point_spotlight = {"LightOn", "LightOff"},
	beam_spotlight = {"LightOn", "LightOff"}
}

-- Maps made for this plugin start with their lights off and give them names like "power_b1_east". These only ever work
-- with a powered junction box, and all lights with the same name switch together.
local POWER_LIGHT_PREFIX = "power_"

-- The entities of this plugin, in the order they were placed. Machines from other plugins are only part of the grid
-- through their wires.
PLUGIN.nodes = PLUGIN.nodes or {}

ix.log.AddType("electricalAction", function(client, action, name)
	return string.format("%s used \"%s\" on %s.", client:Name(), action, name)
end)

ix.log.AddType("electricalExplosion", function(client, name)
	return string.format("%s blew up %s.", client:Name(), name)
end, FLAG_DANGER)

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

-- Whether alarms should go off: a reactor is too hot, was shot until it nearly broke, or just exploded
function PLUGIN:IsReactorEmergency()
	for _, entity in ipairs(self.nodes) do
		if (IsValid(entity) and entity.powerKind == "reactor" and
			(entity:GetTemperature() > self.alarmTemperature or (entity.emergencyUntil or 0) > CurTime())) then
			return true
		end
	end

	return false
end

function PLUGIN:SoundReactorAlarm(entity)
	if ((entity.nextAlarm or 0) > CurTime()) then return end

	entity.nextAlarm = CurTime() + self.reactorAlarm.length
	entity:EmitSound(self.reactorAlarm.path, REACTOR_ALARM_LEVEL)
end

-- A blast with fires around it. The attacker and the inflictor can be gone already.
function PLUGIN:CreateExplosion(position, inflictor, attacker, radius, damage, fires)
	inflictor = IsValid(inflictor) and inflictor or game.GetWorld()
	attacker = IsValid(attacker) and attacker or inflictor

	local effect = EffectData()
	effect:SetOrigin(position)
	util.Effect("Explosion", effect)

	sound.Play(EXPLOSION_SOUND, position, 140)
	util.ScreenShake(position, 20, 5, 3, radius * 6)
	util.BlastDamage(inflictor, attacker, position, radius, damage)

	-- around it, they fall to the ground by themselves
	for i = 1, fires do
		local direction = Angle(0, 360 / fires * i, 0):Forward()
		local trace = util.TraceLine({
			start = position,
			endpos = position + direction * math.random(80, 160),
			filter = inflictor
		})

		local fire = ents.Create("env_fire")
		fire:SetPos(trace.HitPos - direction * 8)
		fire:SetKeyValue("health", FIRE_TIME)
		fire:SetKeyValue("firesize", math.random(60, 110))
		fire:SetKeyValue("damagescale", 2)
		fire:SetKeyValue("spawnflags", 4 + 128) -- starts burning, deleted when it's out
		fire:Spawn()
		fire:Activate()

		SafeRemoveEntityDelayed(fire, FIRE_TIME)
	end
end

-- Shot until there was nothing left of it, or overheated too often. The fuel is gone, and with any in it everyone
-- around gets irradiated.
function PLUGIN:ExplodeReactor(entity, attacker)
	local position = entity:WorldSpaceCenter()
	local bFuel = false

	for i = 1, self.rodSlots do
		bFuel = bFuel or entity:GetFuel(i) > 0
		entity:SetFuel(i, -1)
	end

	entity:SetEnabled(false)
	entity:SetOutput(0)
	entity:SetCondition(0)
	entity:SetUnstableTime(0)
	entity.emergencyUntil = CurTime() + EXPLOSION_ALARM_TIME

	if (!IsValid(attacker)) then
		attacker = entity
	elseif (attacker:IsPlayer()) then
		ix.log.Add(attacker, "electricalExplosion", self:GetNodeName(entity))
	end

	self:CreateExplosion(position, entity, attacker, EXPLOSION_RADIUS, EXPLOSION_DAMAGE, FIRES)

	if (bFuel) then
		for _, client in ipairs(player.GetAll()) do
			if (client:Alive() and client:GetPos():DistToSqr(position) <= RADIATION_RADIUS * RADIATION_RADIUS) then
				local radiation = DamageInfo()
				radiation:SetDamage(RADIATION_DAMAGE)
				radiation:SetDamageType(DMG_RADIATION)
				radiation:SetAttacker(attacker)
				radiation:SetInflictor(entity)
				client:TakeDamageInfo(radiation)
			end
		end
	end

	self:Alert("powerAlertExplosion", self:GetNodeName(entity))
end

function PLUGIN:GetPowerLights()
	local groups = {}

	for class, inputs in pairs(LIGHT_INPUTS) do
		for _, light in ipairs(ents.FindByClass(class)) do
			local name = light:GetName()

			if (name:StartsWith(POWER_LIGHT_PREFIX)) then
				groups[name] = groups[name] or {}
				groups[name][#groups[name] + 1] = {entity = light, position = light:GetPos(), inputs = inputs}
			end
		end
	end

	return groups
end

-- A group is on while any powered box reaches one of its lights. Only changes are sent to the map.
function PLUGIN:UpdatePowerLights()
	local boxes = {}

	for _, entity in ipairs(self.nodes) do
		if (IsValid(entity) and entity.powerKind == "junction" and entity:GetLightRadius() > 0 and
			entity:GetNetVar("powered")) then
			boxes[#boxes + 1] = {position = entity:GetPos(), radius = entity:GetLightRadius() ^ 2}
		end
	end

	for name, lights in pairs(self.powerLights) do
		local bOn = false

		for _, light in ipairs(lights) do
			for _, box in ipairs(boxes) do
				if (light.position:DistToSqr(box.position) <= box.radius) then
					bOn = true
					break
				end
			end

			if (bOn) then break end
		end

		if (bOn == (self.powerLightStates[name] or false)) then continue end

		self.powerLightStates[name] = bOn

		for _, light in ipairs(lights) do
			if (IsValid(light.entity)) then
				light.entity:Fire(bOn and light.inputs[1] or light.inputs[2])
			end
		end
	end
end

-- The map's lights are new after a cleanup and off again
function PLUGIN:ResetPowerLights()
	self.powerLights = self:GetPowerLights()
	self.powerLightStates = {}
	self:UpdatePowerLights()
end

function PLUGIN:PostCleanupMap()
	self:ResetPowerLights()
end

function PLUGIN:SetMapLights(junction, bOn)
	if (!self.powerLights) then
		self:ResetPowerLights()
	end

	if (next(self.powerLights)) then
		self:UpdatePowerLights()
		return
	end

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

-- Anyone who can run the reactor is enough for it to use fuel, also staff without the job
function PLUGIN:IsFuelUsed()
	local count = 0

	for _, client in ipairs(player.GetAll()) do
		if (self:IsElectrician(client)) then
			count = count + 1
		end
	end

	return count >= ix.config.Get("electricalMinWorkers")
end

-- The first time only damages it. If it happens again before it has settled down, the core doesn't hold.
function PLUGIN:OverheatReactor(entity)
	if (entity:GetUnstableTime() > 0) then
		self:ExplodeReactor(entity)
		return
	end

	local minutes = ix.config.Get("electricalMeltdownTime")

	entity:SetUnstableTime(minutes * 60)
	self:Spark(entity:WorldSpaceCenter())
	self:Alert(minutes > 0 and "powerAlertUnstable" or "powerAlertScram", self:GetNodeName(entity), minutes)
end

function PLUGIN:UpdateReactor(entity, seconds)
	local bFuelUsed = self:IsFuelUsed()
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
		bFuelUsed and ix.config.Get("electricalFuelTime") * 60 or 0)

	entity:SetEnabled(reactor.enabled)
	entity:SetTemperature(reactor.temperature)
	entity:SetCondition(reactor.condition)
	entity:SetOutput(reactor.output)
	entity:SetFuelPaused(!bFuelUsed)
	entity:SetUnstableTime(math.max(0, entity:GetUnstableTime() - seconds))

	for i = 1, self.rodSlots do
		if (entity:GetFuel(i) >= 0) then
			entity:SetFuel(i, reactor.fuel[i])
		end
	end

	if (result == "scram") then
		self:OverheatReactor(entity)
	elseif (result == "fuel") then
		self:Alert("powerAlertNoFuel", self:GetNodeName(entity))
	end

	if (reactor.enabled and reactor.temperature > self.alarmTemperature) then
		self:SoundReactorAlarm(entity)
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
			local Update = entity.bGasReactor and self.UpdateGasReactor
				or entity.bWoodGenerator and self.UpdateWoodGenerator or self.UpdateReactor

			Add(entity, {kind = "reactor", conducts = true, output = Update(self, entity, seconds)})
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
		elseif (entity.bNeedsWire or !self:WorksUnwired(entity) or self:HasWires(entity)) then
			Add(entity, {kind = "consumer", demand = entity.powerDemand})
		else
			self:SetPowered(entity, nil) -- in case the config was just turned off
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

	-- The ones from other plugins that aren't wired to anything
	for class, demand in pairs(self.machines) do
		for _, entity in ipairs(ents.FindByClass(class)) do
			if (byEntity[entity]) then continue end

			if (self:WorksUnwired(entity)) then
				self:SetPowered(entity, nil)
			else
				Add(entity, {kind = "consumer", demand = demand})
			end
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
	self:UpdateGasTanks(seconds)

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
		-- This is for pinning it. The use key also finds machines next to where someone is looking, and would connect
		-- the wire to them, or put it away if it's the one it started at.
		if (client:KeyDown(IN_WALK)) then
			client.ixNextElectricalUse = CurTime() + 0.5
			return false
		end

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
