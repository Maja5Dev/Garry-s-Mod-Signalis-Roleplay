local PLUGIN = PLUGIN

local SWITCH_SOUND = "buttons/lever7.wav"
local REPAIR_SOUND = "eternalis/environment/mechanics/metal/unhook.wav"
local DONE_SOUND = "eternalis/environment/mechanics/metal/drop.wav"

local WRENCH = "wrench_socket"
local FUSE = "fuse"
local FUEL_ROD = "fuel_rod"
local SPENT_ROD = "spent_fuel_rod"

local REACTOR_START_CONDITION = 20
local REACTOR_REPAIR = 25
local SPLICE_LENGTH = 2

local function GetItem(client, uniqueID)
	local inventory = client:GetCharacter():GetInventory()

	-- broken tools don't count
	if (ix.condition) then
		return ix.condition.FindItem(inventory, uniqueID)
	end

	return inventory:HasItem(uniqueID)
end

local function NeedItem(client, uniqueID)
	local item = GetItem(client, uniqueID)

	if (!item) then
		client:NotifyLocalized("powerNeedItem", ix.item.list[uniqueID].name)
	elseif (client.ixNeededItems) then
		client.ixNeededItems[item] = true
	end

	return item
end

-- Something that takes a while. Check runs before and after, since anything can happen in the meantime.
local function DoTimed(client, entity, phrase, time, Check, OnDone, bQuiet)
	if ((client.ixElectricalBusy or 0) > CurTime() or !Check()) then return end

	client.ixElectricalBusy = CurTime() + time + 1
	client:SetAction(L(phrase, client), time)

	if (!bQuiet) then
		entity:EmitSound(REPAIR_SOUND, 65)
	end

	client:DoStaredAction(entity, function()
		client.ixElectricalBusy = nil

		-- the tools it needed wear down a bit
		client.ixNeededItems = {}

		if (client:GetCharacter() and Check()) then
			local needed = client.ixNeededItems

			OnDone()

			for item in pairs(needed) do
				if (ix.condition and ix.item.instances[item.id]) then
					ix.condition.WearTool(item)
				end
			end

			if (!bQuiet) then
				entity:EmitSound(DONE_SOUND, 65)
			end
		end

		client.ixNeededItems = nil
	end, time, function()
		if (IsValid(client)) then
			client.ixElectricalBusy = nil
			client:SetAction()
		end
	end, PLUGIN.useDistance)
end

local function ToNumber(value, minimum, maximum)
	value = tonumber(value)

	-- NaN is the only number that isn't itself
	if (!value or value != value) then return end

	return math.Clamp(value, minimum, maximum)
end

-- Faults can always be repaired, this is only about the condition
local function CanRepairCondition(client)
	if (ix.config.Get("electricalNoManualRepair")) then
		client:NotifyLocalized("powerNoManualRepair")
		return false
	end

	return true
end

local shared = {}

function shared.rename(client, entity, value)
	entity:SetLabel(string.Trim(value):utf8sub(1, 40))
	PLUGIN:SyncWiresOf(entity)
end

function shared.wire(client, entity)
	if (PLUGIN:IsConnectable(entity)) then
		PLUGIN:StartWire(client, entity)
	end
end

local function GetWireOf(entity, value)
	local id = tonumber(value)
	local wire = id and PLUGIN.wires[id]

	if (wire and (wire.a == entity or wire.b == entity)) then
		return id, wire
	end
end

function shared.cut(client, entity, value)
	local id = GetWireOf(entity, value)

	if (id) then
		PLUGIN:RemoveWire(id)
		entity:EmitSound(REPAIR_SOUND, 65)
	end
end

function shared.splice(client, entity, value)
	DoTimed(client, entity, "powerActionWire", 6, function()
		local _, wire = GetWireOf(entity, value)

		if (!wire or !wire.broken) then
			return false
		end

		if (!client:IsStaff() and !PLUGIN:FindCable(client, SPLICE_LENGTH)) then
			client:NotifyLocalized("powerNeedCable", SPLICE_LENGTH)
			return false
		end

		return true
	end, function()
		if (PLUGIN:TakeCable(client, SPLICE_LENGTH)) then
			PLUGIN:SetWireBroken(tonumber(value), false)
		end
	end)
end

-- Admins set the state of a machine directly, CanUseAction checks that they are one
function shared.adminCondition(client, entity, value)
	if (PLUGIN:HasCondition(entity)) then
		entity:SetCondition(ToNumber(value, 0, 100) or entity:GetCondition())
	end
end

function shared.adminFilter(client, entity, value)
	if (entity.filterItem) then
		entity:SetFilter(ToNumber(value, 0, 100) or entity:GetFilter())
	end
end

function shared.adminFault(client, entity, value)
	local phrases = PLUGIN:GetFaultPhrases(entity)
	local fault = phrases and ToNumber(value, 0, #phrases)

	if (!fault) then return end

	fault = math.floor(fault)

	if (fault == 0) then
		entity:SetFault(0)
	elseif (entity.machineKind) then
		ix.plugin.Get("maintenance_department"):BreakMachine(entity, fault)
	else
		PLUGIN:BreakJunction(entity, fault)
	end
end

local reactor = {}

function reactor.controlRods(client, entity, value)
	entity:SetControlRods(ToNumber(value, 0, 100) or entity:GetControlRods())
end

function reactor.coolant(client, entity, value)
	entity:SetCoolant(ToNumber(value, 0, 100) or entity:GetCoolant())
end

function reactor.toggle(client, entity)
	if (!entity:GetEnabled()) then
		local bHasFuel = false

		for i = 1, PLUGIN.rodSlots do
			bHasFuel = bHasFuel or entity:GetFuel(i) > 0
		end

		if (!bHasFuel) then
			client:NotifyLocalized("powerReactorNoFuel")
			return
		elseif (entity:GetCondition() < REACTOR_START_CONDITION) then
			client:NotifyLocalized("powerReactorDamaged")
			return
		elseif (entity:GetTemperature() >= PLUGIN.alarmTemperature) then
			client:NotifyLocalized("powerReactorHot", PLUGIN.alarmTemperature)
			return
		end
	end

	entity:SetEnabled(!entity:GetEnabled())
	entity:EmitSound(SWITCH_SOUND, 75)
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

function reactor.insertRod(client, entity, value)
	local slot = math.floor(ToNumber(value, 1, PLUGIN.rodSlots) or 1)

	DoTimed(client, entity, "powerActionRodIn", 6, function()
		return entity:GetFuel(slot) < 0 and CanService(client, entity) and NeedItem(client, FUEL_ROD) != false
	end, function()
		local item = GetItem(client, FUEL_ROD)

		entity:SetFuel(slot, item:GetData("fuel", 100))
		item:Remove()
	end)
end

function reactor.removeRod(client, entity, value)
	local slot = math.floor(ToNumber(value, 1, PLUGIN.rodSlots) or 1)

	DoTimed(client, entity, "powerActionRodOut", 6, function()
		return entity:GetFuel(slot) >= 0 and CanService(client, entity)
	end, function()
		local fuel = entity:GetFuel(slot)
		local uniqueID = fuel > 0 and FUEL_ROD or SPENT_ROD
		local data = fuel > 0 and {fuel = fuel} or nil

		entity:SetFuel(slot, -1)

		if (!client:GetCharacter():GetInventory():Add(uniqueID, 1, data)) then
			ix.item.Spawn(uniqueID, client:GetPos() + Vector(0, 0, 16), nil, angle_zero, data)
		end
	end)
end

function reactor.repair(client, entity)
	DoTimed(client, entity, "powerActionRepair", 15, function()
		return entity:GetCondition() < 100 and CanRepairCondition(client) and CanService(client, entity)
			and NeedItem(client, WRENCH) != false
	end, function()
		entity:SetCondition(math.min(100, entity:GetCondition() + REACTOR_REPAIR))
	end)
end

local battery = {}

function battery.toggle(client, entity)
	entity:SetEnabled(!entity:GetEnabled())
	entity:EmitSound(SWITCH_SOUND, 70)
end

function battery.repair(client, entity)
	DoTimed(client, entity, "powerActionRepair", 10, function()
		return entity:GetCondition() < 100 and CanRepairCondition(client) and NeedItem(client, WRENCH) != false
			and NeedItem(client, FUSE) != false
	end, function()
		GetItem(client, FUSE):Remove()
		entity:SetCondition(100)
	end)
end

local junction = {}
junction.toggle = battery.toggle

function junction.priority(client, entity)
	entity:SetPriority(entity:GetPriority() % 3 + 1)
end

function junction.lightRadius(client, entity, value)
	if (!client:IsStaff()) then return end

	-- Lights that are no longer covered shouldn't stay off
	PLUGIN:SetMapLights(entity, true)
	entity:SetLightRadius(math.floor(ToNumber(value, 0, 4096) or 0))
	PLUGIN:SetMapLights(entity, entity:GetNetVar("powered", false))
end

local function Shock(client, entity)
	if (!entity:GetEnabled() or !entity.bPowerLive) then return end

	PLUGIN:Spark(entity:WorldSpaceCenter())

	local damage = DamageInfo()
	damage:SetDamage(ix.config.Get("electricalShockDamage"))
	damage:SetDamageType(DMG_SHOCK)
	damage:SetAttacker(entity)
	damage:SetInflictor(entity)
	client:TakeDamageInfo(damage)
	client:NotifyLocalized("powerShocked")
end

function junction.repair(client, entity)
	local fault = entity:GetFault()

	if (fault == PLUGIN.FAULT_TRIPPED) then
		entity:SetFault(PLUGIN.FAULT_NONE)
		entity:EmitSound(SWITCH_SOUND, 70)
	elseif (fault == PLUGIN.FAULT_FUSE or fault == PLUGIN.FAULT_LOOSE) then
		local bFuse = fault == PLUGIN.FAULT_FUSE

		DoTimed(client, entity, bFuse and "powerActionFuse" or "powerActionTighten", bFuse and 5 or 8, function()
			return entity:GetFault() == fault and NeedItem(client, bFuse and FUSE or WRENCH) != false
		end, function()
			if (bFuse) then
				GetItem(client, FUSE):Remove()
			end

			entity:SetFault(PLUGIN.FAULT_NONE)
			Shock(client, entity)
		end)
	end
end

local alarm = {}
alarm.toggle = battery.toggle

function alarm.automatic(client, entity)
	entity:SetAutomatic(!entity:GetAutomatic())
	entity:EmitSound(SWITCH_SOUND, 70)
end

function alarm.sound(client, entity)
	entity:SetAlarmSound(entity:GetAlarmSound() % #PLUGIN.alarmSounds + 1)
end

function alarm.all(client, entity)
	local bEnabled = !entity:GetEnabled()

	for _, other in ipairs(ents.FindByClass("ix_power_alarm")) do
		other:SetEnabled(bEnabled)
	end

	entity:EmitSound(SWITCH_SOUND, 70)
end

-- Used by other departments for their own machines. They add their actions to PLUGIN.actions by class.
PLUGIN.DoTimed = DoTimed
PLUGIN.NeedItem = NeedItem
PLUGIN.ToNumber = ToNumber
PLUGIN.CanRepairCondition = CanRepairCondition

PLUGIN.actions = {
	ix_power_reactor = reactor,
	ix_power_battery = battery,
	ix_power_junction = junction,
	ix_power_lamp = {},
	ix_power_alarm = alarm,
	ix_comm_terminal = {}
}

-- Set often while a slider is dragged, so they aren't worth a log line each
local quiet = {controlRods = true, coolant = true, gasFlow = true, airFlow = true, draught = true, lightRadius = true, heat = true, price = true}

net.Receive("ixElectricalAction", function(_, client)
	local entity = net.ReadEntity()
	local action = net.ReadString()
	local value = net.ReadString()

	if (!IsValid(entity) or !client:Alive() or client:IsRestricted()) then return end

	local actions = PLUGIN.actions[entity:GetClass()]
	local Run = actions and (actions[action] or shared[action])

	if (!Run or !PLUGIN:CanUseAction(client, entity, action) or !PLUGIN:IsInReach(client, entity)) then return end

	Run(client, entity, value)

	if (!quiet[action]) then
		ix.log.Add(client, "electricalAction", action, PLUGIN:GetNodeName(entity))
	end
end)
