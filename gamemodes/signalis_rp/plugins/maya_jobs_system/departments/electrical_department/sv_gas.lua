local PLUGIN = PLUGIN

-- Everything about gas: the reactor that burns it, the tanks that hold it and what happens when they are shot.

local AMBIENT = 20
local HEATING = 10 -- degrees per second when everything is open and mixed well
local COOLING_BASE = 1 / 300 -- share of the heat lost every second
local COOLING_AIR = 1 / 80 -- and how much a fully open air valve adds to that

local BUILDUP = 0.04 -- percent of unburnt gas per second, for every percent that the gas is opened further than the air
local VENTING = 3 -- percent that gets out per second when there isn't too much gas
local BUILDUP_WEAR = 0.2 -- condition lost per second while there is too much of it
local FLASHBACK_WEAR = 35

local LEAK_CONDITION = 50 -- tanks in a worse state than this lose gas
local LEAK_SPEED = 1 / 90 -- bottles per second

local TANK_RADIUS, TANK_DAMAGE = 300, 150 -- of a single full bottle
local MIN_EXPLOSION = 0.02 -- bottles, with less gas than that a tank only bursts

local START_CONDITION = 20
local REPAIR = 25
local WRENCH = "wrench_socket"

local VALVE_SOUND = "eternalis/environment/mechanics/metal/unhook.wav"
local SWITCH_SOUND = "buttons/lever7.wav"
local HOSE_SOUND = "eternalis/environment/ambience/oneshots/steam_burst.wav"
local BURST_SOUND = "physics/metal/metal_barrel_impact_hard%d.wav"

local WEAPON_DAMAGE = bit.bor(DMG_BULLET, DMG_BUCKSHOT, DMG_SNIPER, DMG_AIRBOAT, DMG_BLAST, DMG_BURN)

-- Moves a gas reactor forward in time, the tanks have this many bottles of gas left. Returns how many it used, and
-- "flashback" or "fuel" if it just shut itself down.
function PLUGIN:StepGasReactor(reactor, seconds, maxOutput, bottleSeconds, available)
	local reaction = reactor.enabled and available > 0 and self:GetGasReaction(reactor.gas, reactor.air) or 0
	local cooling = COOLING_BASE + (reactor.enabled and COOLING_AIR * reactor.air / 100 or 0)

	reactor.temperature = math.max(AMBIENT, reactor.temperature
		+ (HEATING * reaction - cooling * (reactor.temperature - AMBIENT)) * seconds)
	reactor.output = maxOutput * reaction * self:GetEfficiency(reactor.temperature)

	local excess = reactor.enabled and available > 0 and reactor.gas - reactor.air or 0

	if (excess > 0) then
		reactor.buildup = math.min(100, reactor.buildup + excess * BUILDUP * seconds)
	else
		reactor.buildup = math.max(0, reactor.buildup - VENTING * seconds)
	end

	if (!reactor.enabled) then
		return 0
	end

	if (reactor.buildup > self.gasAlarmBuildup) then
		reactor.condition = math.max(0, reactor.condition - BUILDUP_WEAR * seconds)
	end

	local used = bottleSeconds > 0 and math.min(available, reactor.gas / 100 * seconds / bottleSeconds) or 0
	local result

	if (reactor.buildup >= 100 or reactor.condition <= 0) then
		reactor.condition = math.max(0, reactor.condition - FLASHBACK_WEAR)
		reactor.buildup = 0
		result = "flashback"
	elseif (available - used <= 0.0001) then
		result = "fuel"
	end

	if (result) then
		reactor.enabled = false
		reactor.output = 0
	end

	return used, result
end

function PLUGIN:GetGasTanks()
	local tanks = {}

	for _, entity in ipairs(self.nodes) do
		if (IsValid(entity) and entity.bGasTank and !entity.bExploding) then
			tanks[#tanks + 1] = entity
		end
	end

	return tanks
end

function PLUGIN:GetConnectedTanks(reactor)
	local tanks = {}

	for _, tank in ipairs(self:GetGasTanks()) do
		if (tank:GetReactor() == reactor) then
			tanks[#tanks + 1] = tank
		end
	end

	return tanks
end

local function GetHoseLength(tank, reactor)
	return reactor:NearestPoint(tank:WorldSpaceCenter()):Distance(tank:WorldSpaceCenter())
end

-- The closest reactor that the hose of a tank reaches and that has an inlet left
function PLUGIN:FindGasReactor(tank)
	local closest, closestDistance

	for _, entity in ipairs(self.nodes) do
		if (!IsValid(entity) or !entity.bGasReactor or #self:GetConnectedTanks(entity) >= self.gasInlets) then continue end

		local distance = GetHoseLength(tank, entity)

		if (distance <= self.hoseLength and distance < (closestDistance or math.huge)) then
			closest, closestDistance = entity, distance
		end
	end

	return closest
end

function PLUGIN:ConnectTank(tank)
	local reactor = self:FindGasReactor(tank)

	if (!reactor) then
		return false
	end

	tank:SetReactor(reactor)
	tank:SetConnected(true)

	return true
end

function PLUGIN:DisconnectTank(tank)
	tank:SetReactor(NULL)
	tank:SetConnected(false)
end

function PLUGIN:UpdateGasTanks(seconds)
	for _, tank in ipairs(self:GetGasTanks()) do
		local reactor = tank:GetReactor()

		if (IsValid(reactor)) then
			-- someone carried it away
			if (GetHoseLength(tank, reactor) > self.hoseLength) then
				self:DisconnectTank(tank)
				tank:EmitSound(HOSE_SOUND, 60, 100, 0.6)
			end
		elseif (tank:GetConnected() and !self:ConnectTank(tank)) then
			-- the reactor is gone. After a restart this finds the one it was connected to
			self:DisconnectTank(tank)
		end

		tank:SetLeaking(tank:GetCondition() < LEAK_CONDITION and tank:GetGas() > 0)

		if (tank:GetLeaking()) then
			tank:TakeGas(LEAK_SPEED * seconds)
		end
	end
end

function PLUGIN:UpdateGasReactor(entity, seconds)
	local bFuelUsed = self:IsFuelUsed()
	local tanks = self:GetConnectedTanks(entity)
	local available, capacity = 0, 0

	for _, tank in ipairs(tanks) do
		available = available + tank:GetGasAmount()
		capacity = capacity + tank:GetCapacity()
	end

	local reactor = {
		enabled = entity:GetEnabled(),
		gas = entity:GetGasFlow(),
		air = entity:GetAirFlow(),
		temperature = entity:GetTemperature(),
		condition = entity:GetCondition(),
		buildup = entity:GetBuildup()
	}

	local used, result = self:StepGasReactor(reactor, seconds, ix.config.Get("electricalGasReactorOutput"),
		bFuelUsed and ix.config.Get("electricalGasBottleTime") * 60 or 0, available)

	-- the ones with the least go first, so they can be replaced while the others are still feeding it
	table.sort(tanks, function(a, b)
		return a:GetGasAmount() < b:GetGasAmount()
	end)

	local left = used

	for _, tank in ipairs(tanks) do
		left = left - tank:TakeGas(left)
	end

	entity:SetEnabled(reactor.enabled)
	entity:SetTemperature(reactor.temperature)
	entity:SetCondition(reactor.condition)
	entity:SetBuildup(reactor.buildup)
	entity:SetOutput(reactor.output)
	entity:SetFuelPaused(!bFuelUsed)
	entity:SetGasLeft(available - used)
	entity:SetGasCapacity(capacity)
	entity:SetUnstableTime(math.max(0, entity:GetUnstableTime() - seconds))

	if (result == "flashback") then
		self:FlashbackReactor(entity)
	elseif (result == "fuel") then
		self:Alert("powerAlertNoFuel", self:GetNodeName(entity))
	end

	if (reactor.enabled and reactor.buildup > self.gasAlarmBuildup) then
		entity.emergencyUntil = CurTime() + seconds * 2
		self:SoundReactorAlarm(entity)
	end

	return reactor.output
end

-- The unburnt gas went off inside. Like with the other reactor, the second time in a row is one too many.
function PLUGIN:FlashbackReactor(entity)
	if (entity:GetUnstableTime() > 0) then
		self:ExplodeReactor(entity)
		return
	end

	local minutes = ix.config.Get("electricalMeltdownTime")

	entity:SetUnstableTime(minutes * 60)
	entity:EmitSound("ambient/explosions/explode_4.wav", 90, 120)
	util.ScreenShake(entity:GetPos(), 8, 5, 1, 800)
	self:Spark(entity:WorldSpaceCenter())
	self:Alert(minutes > 0 and "powerAlertFlashbackUnstable" or "powerAlertFlashback", self:GetNodeName(entity), minutes)
end

-- How strong it is depends on how much gas there was, in bottles. A tank with ten of them isn't ten times as bad.
function PLUGIN:ExplodeGas(position, amount, inflictor, attacker)
	if (amount < MIN_EXPLOSION) then
		sound.Play(string.format(BURST_SOUND, math.random(1, 3)), position, 80)
		return
	end

	local strength = math.max(0.4, amount ^ (1 / 3)) * ix.config.Get("electricalGasExplosion") / 100

	self:CreateExplosion(position, inflictor, attacker, TANK_RADIUS * strength, TANK_DAMAGE * strength,
		math.Clamp(math.ceil(amount * 2), 1, 6))
end

function PLUGIN:ExplodeTank(tank, attacker, delay)
	if (tank.bExploding) then return end

	tank.bExploding = true

	-- not all in the same moment when they stand next to each other
	timer.Simple(delay or 0, function()
		if (!IsValid(tank)) then return end

		local amount = tank:GetGasAmount()

		if (amount >= MIN_EXPLOSION) then
			self:Alert("powerAlertExplosion", self:GetNodeName(tank))

			if (IsValid(attacker) and attacker:IsPlayer()) then
				ix.log.Add(attacker, "electricalExplosion", self:GetNodeName(tank))
			end
		end

		self:ExplodeGas(tank:WorldSpaceCenter(), amount, tank, attacker)
		tank:Remove()
	end)
end

function PLUGIN:DamageTank(tank, damageInfo)
	local health = ix.config.Get("electricalGasTankHealth") * tank.toughness

	if (health <= 0 or tank.bExploding or !damageInfo:IsDamageType(WEAPON_DAMAGE)) then return end

	tank:SetCondition(math.max(0, tank:GetCondition() - damageInfo:GetDamage() / health * 100))

	if (tank:GetCondition() <= 0) then
		self:ExplodeTank(tank, damageInfo:GetAttacker(), damageInfo:IsDamageType(DMG_BLAST) and math.Rand(0.1, 0.4) or 0)
	end
end

-- Staff can spawn the models of gas tanks as props, they turn into real ones
function PLUGIN:PlayerSpawnedProp(client, model, entity)
	if (!client:IsStaff() or !self.gasModels[model:lower():gsub("\\", "/")]) then return end

	-- the undo entry is only made after this
	timer.Simple(0, function()
		if (!IsValid(entity)) then return end

		local class = entity:GetModel() == self.storageModel and "ix_gas_storage" or "ix_gas_tank"
		local tank = ents.Create(class)
		tank.savedModel = entity:GetModel()
		tank:SetPos(entity:GetPos())
		tank:SetAngles(entity:GetAngles())
		tank:Spawn()
		tank:SetLabel(self:GetNewName(tank))

		undo.ReplaceEntity(entity, tank)
		cleanup.ReplaceEntity(entity, tank)
		entity:Remove()
	end)
end

local function CanService(client, entity)
	if (entity:GetEnabled()) then
		client:NotifyLocalized("powerReactorRunning")
		return false
	elseif (entity:GetTemperature() > PLUGIN.serviceTemperature) then
		client:NotifyLocalized("powerReactorHot", PLUGIN.serviceTemperature)
		return false
	end

	return true
end

local reactor = {}

function reactor.gasFlow(client, entity, value)
	entity:SetGasFlow(PLUGIN.ToNumber(value, 0, 100) or entity:GetGasFlow())
end

function reactor.airFlow(client, entity, value)
	entity:SetAirFlow(PLUGIN.ToNumber(value, 0, 100) or entity:GetAirFlow())
end

function reactor.toggle(client, entity)
	if (!entity:GetEnabled()) then
		local available = 0

		for _, tank in ipairs(PLUGIN:GetConnectedTanks(entity)) do
			available = available + tank:GetGasAmount()
		end

		if (available <= 0) then
			client:NotifyLocalized("powerGasNoFuel")
			return
		elseif (entity:GetCondition() < START_CONDITION) then
			client:NotifyLocalized("powerReactorDamaged")
			return
		end
	end

	entity:SetEnabled(!entity:GetEnabled())
	entity:EmitSound(SWITCH_SOUND, 75)
end

function reactor.repair(client, entity)
	PLUGIN.DoTimed(client, entity, "powerActionRepair", 10, function()
		return entity:GetCondition() < 100 and PLUGIN.CanRepairCondition(client) and CanService(client, entity)
			and PLUGIN.NeedItem(client, WRENCH) != false
	end, function()
		entity:SetCondition(math.min(100, entity:GetCondition() + REPAIR))
	end)
end

local tank = {}

function tank.connect(client, entity)
	if (entity:GetConnected()) then
		PLUGIN:DisconnectTank(entity)
		entity:EmitSound(VALVE_SOUND, 65)
		return
	end

	PLUGIN.DoTimed(client, entity, "powerActionHose", 4, function()
		if (entity:GetConnected()) then
			return false
		end

		if (!PLUGIN:FindGasReactor(entity)) then
			client:NotifyLocalized("powerGasNoReactor", math.Round(PLUGIN:UnitsToMetres(PLUGIN.hoseLength)))
			return false
		end

		return true
	end, function()
		PLUGIN:ConnectTank(entity)
	end)
end

function tank.repair(client, entity)
	PLUGIN.DoTimed(client, entity, "powerActionRepair", 8, function()
		return entity:GetCondition() < 100 and PLUGIN.CanRepairCondition(client)
			and PLUGIN.NeedItem(client, WRENCH) != false
	end, function()
		entity:SetCondition(100)
	end)
end

local bottle = table.Copy(tank)

function bottle.pickup(client, entity)
	PLUGIN.DoTimed(client, entity, "powerActionPickup", 2, function()
		return entity:CanPickUp() and !entity.bExploding
	end, function()
		local bSuccess, fault = client:GetCharacter():GetInventory():Add("gas_tank", 1, {gas = entity:GetGas()})

		if (!bSuccess) then
			client:NotifyLocalized(fault or "noFit")
			return
		end

		entity:Remove()
	end)
end

local storage = table.Copy(tank)

-- The bottle or canister in the inventory with the most or the least gas, that still has some or still has room
local function FindBottle(client, bFull)
	local found, foundGas

	for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
		if (item.base != "base_gas") then continue end

		local gas = item:GetGas()

		if (bFull and gas > 0 and gas > (foundGas or 0) or !bFull and gas < 100 and gas < (foundGas or 100)) then
			found, foundGas = item, gas
		end
	end

	return found
end

local function AddTransfer(action, bEmptyBottle)
	storage[action] = function(client, entity)
		PLUGIN.DoTimed(client, entity, "powerActionGas", 6, function()
			if (!FindBottle(client, bEmptyBottle)) then
				client:NotifyLocalized(bEmptyBottle and "powerGasNoFull" or "powerGasNoEmpty")
				return false
			end

			return bEmptyBottle and entity:GetGas() < 100 or !bEmptyBottle and entity:GetGas() > 0
		end, function()
			local item = FindBottle(client, bEmptyBottle)

			if (bEmptyBottle) then
				local moved = math.min(item:GetGasAmount(), entity:GetCapacity() - entity:GetGasAmount())

				entity:TakeGas(-moved)
				item:AddGas(-moved)
			else
				item:AddGas(entity:TakeGas(item:GetGasRoom()))
			end
		end)
	end
end

AddTransfer("fill", true)
AddTransfer("drain", false)

PLUGIN.actions.ix_gas_reactor = reactor
PLUGIN.actions.ix_gas_tank = bottle
PLUGIN.actions.ix_gas_storage = storage
