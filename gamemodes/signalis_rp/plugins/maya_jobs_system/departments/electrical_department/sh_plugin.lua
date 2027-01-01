local PLUGIN = PLUGIN

PLUGIN.name = "Electrical department"
PLUGIN.author = "Maya"
PLUGIN.description = "A reactor, backup batteries, junction boxes and wires that the electrical department keeps running."

PLUGIN.department = "electrical_department"

-- Kilowatts used by machines from other plugins once they are wired to a junction box. The electricalOthersNeedWire
-- config decides whether they work without a wire.
PLUGIN.machines = {
	ix_vendingmachine = 10,
	ix_rationdispenser = 15,
	ix_wage_terminal = 5,
	ix_wage_personnel_terminal = 5,
	ix_writing_photocopier = 10,
	ix_intercom = 2
}

-- Junction box faults
PLUGIN.FAULT_NONE = 0
PLUGIN.FAULT_TRIPPED = 1
PLUGIN.FAULT_FUSE = 2
PLUGIN.FAULT_LOOSE = 3

PLUGIN.junctionCapacity = 150 -- kilowatts a box can hand out before its breaker trips
PLUGIN.junctionLightDemand = 20 -- kilowatts used by the map lights of a box

PLUGIN.rodSlots = 4
PLUGIN.optimalMin = 500 -- the reactor only gives its full output between these temperatures
PLUGIN.optimalMax = 750
PLUGIN.alarmTemperature = 850
PLUGIN.meltTemperature = 1000 -- the reactor shuts itself down and takes damage here
PLUGIN.serviceTemperature = 200 -- fuel rods can only be handled below this

PLUGIN.batteryDischarge = 150
PLUGIN.batteryCharge = 50
PLUGIN.batteryMinCondition = 20 -- a battery array in a worse state than this doesn't work

-- The next one starts when the last one ends, so the length has to fit the file
PLUGIN.alarmSounds = {
	{path = "eternalis/environment/alarms/alarm_klaxon.wav", length = 4},
	{path = "eternalis/environment/alarms/alarm_siren.wav", length = 5},
	{path = "eternalis/environment/alarms/alarm_pulse.wav", length = 2.4}
}

PLUGIN.reactorAlarm = {path = "eternalis/environment/alarms/reactor_alarm.wav", length = 5.5} -- the rest is only echo

PLUGIN.gasInlets = 4 -- how many tanks a gas reactor can be fed by
PLUGIN.hoseLength = 200
PLUGIN.gasAlarmBuildup = 60 -- percent of unburnt gas in the gas reactor

PLUGIN.woodCapacity = 20 -- how many pieces of wood fit into a wood generator
PLUGIN.woodAshLimit = 50 -- percent of ash, with more than that the fire burns worse

PLUGIN.storageModel = "models/signalis_rp/gas_storage.mdl"

-- Props with these models turn into working gas tanks when staff spawn them
PLUGIN.gasModels = {
	["models/signalis_rp/gas_tank.mdl"] = true,
	["models/signalis_rp/gas_can.mdl"] = true,
	["models/signalis_rp/gasmix.mdl"] = true,
	[PLUGIN.storageModel] = true,
	["models/props_c17/canister01a.mdl"] = true,
	["models/props_c17/canister02a.mdl"] = true,
	["models/props_c17/canister_propane01a.mdl"] = true,
	["models/props_junk/propane_tank001a.mdl"] = true
}

PLUGIN.useDistance = 128
PLUGIN.maxWirePoints = 24
PLUGIN.maxMessageLength = 300

function PLUGIN:UnitsToMetres(units)
	return units * 0.01905
end

-- How much of the possible heat and power the reactor makes, from 0 to 1. Used up rods react less, so the control rods
-- have to be moved out as the fuel gets old.
function PLUGIN:GetReactivity(reactor)
	if (!reactor.enabled) then
		return 0
	end

	local fuel = 0

	for i = 1, self.rodSlots do
		if (reactor.fuel[i] > 0) then
			fuel = fuel + 0.6 + 0.4 * reactor.fuel[i] / 100
		end
	end

	return fuel / self.rodSlots * (1 - reactor.controlRods / 100)
end

-- The same for the gas reactor. It burns best when both valves are opened equally far.
function PLUGIN:GetGasReaction(gas, air)
	return gas / 100 * math.Clamp(1 - math.abs(gas - air) / 60, 0, 1)
end

function PLUGIN:CanPlayerHoldObject(client, entity)
	if (entity.bGasTank and entity.bMovable) then
		return true
	end
end

-- Machines can use this to find out if they have electricity: ix.plugin.Get("electrical_department"):IsPowered(entity)
-- Server code can also listen to the EntityPowerChanged(entity, bPowered) hook.
function PLUGIN:IsPowered(entity)
	return entity:GetNetVar("powered", true)
end

function PLUGIN:IsConnectable(entity)
	return IsValid(entity) and (entity.powerKind != nil or self.machines[entity:GetClass()] != nil)
end

function PLUGIN:GetNodeName(entity)
	local label = entity.GetLabel and entity:GetLabel() or ""

	return label != "" and label or entity.PrintName or entity:GetClass()
end

function PLUGIN:GetDepartment(character)
	local job = ix.plugin.Get("maya_jobs_system"):GetJob(character)

	return job and job.department
end

function PLUGIN:IsElectrician(client)
	if (!client:GetCharacter()) then
		return false
	end

	if (client:IsStaff() or !ix.config.Get("electricalRequireJob") or !ix.config.Get("JobsSystemEnabled", true)) then
		return true
	end

	return self:GetDepartment(client:GetCharacter()) == self.department
end

-- Machines of other departments (powerKind "machine") are looked after by their own workers, which their
-- CanOperate(client, action) decides. Only the wires on them belong to the electrical department.
local wireActions = {wire = true, cut = true, splice = true}
local adminActions = {adminCondition = true, adminFilter = true, adminFault = true}

function PLUGIN:CanUseAction(client, entity, action)
	if (adminActions[action]) then
		return client:IsAdmin()
	end

	if (entity.CanOperate and !wireActions[action]) then
		return entity:CanOperate(client, action)
	end

	return self:IsElectrician(client)
end

-- Whether something works without being part of the power grid
function PLUGIN:WorksUnwired(entity)
	if (self.machines[entity:GetClass()]) then
		return !ix.config.Get("electricalOthersNeedWire")
	elseif (entity.powerKind == "terminal" or entity.powerKind == "machine") then
		return !ix.config.Get("electricalMachinesNeedWire")
	end

	return !entity.powerKind
end

-- Hydroponic trays have a condition too, but that's how healthy their plants are
function PLUGIN:HasCondition(entity)
	return entity.GetCondition != nil and !entity.bFoodEntity
end

-- What everything that can break is called, in the order of its faults
function PLUGIN:GetFaultPhrases(entity)
	if (entity.powerKind == "junction") then
		return {"powerFault1", "powerFault2", "powerFault3"}
	end

	return entity.GetFaultPhrases and entity:GetFaultPhrases()
end

function PLUGIN:IsInReach(client, entity)
	local position = client:EyePos()

	return entity:NearestPoint(position):DistToSqr(position) <= self.useDistance * self.useDistance
end

ix.config.Add("electricalRequireJob", true, "Whether only the electrical department (and staff) can operate and repair the power grid.", nil, {
	category = "Electrical Department"
})

ix.config.Add("electricalMachinesNeedWire", true, "Whether the machines and terminals of all departments only work once they are wired to a powered junction box. If this is off, unwired ones always work.", nil, {
	category = "Electrical Department"
})

ix.config.Add("electricalOthersNeedWire", false, "The same for vending machines, ration dispensers, wage terminals, photocopiers, computers, cameras and calibration pods.", nil, {
	category = "Electrical Department"
})

ix.config.Add("electricalNoManualRepair", false, "Players cannot repair the condition of reactors, batteries and gas tanks manually, only admins can change it. Broken junction boxes and wires can still be fixed.", nil, {
	category = "Electrical Department"
})

ix.config.Add("electricalMinWorkers", 1, "Nothing breaks while fewer electrical workers than this are online. No fuel is used either, but staff count as workers for that.", nil, {
	data = {min = 0, max = 20},
	category = "Electrical Department"
})

ix.config.Add("electricalReactorOutput", 500, "The highest output of a reactor in kilowatts.", nil, {
	data = {min = 50, max = 5000},
	category = "Electrical Department"
})

ix.config.Add("electricalMeltdownTime", 20, "A reactor that overheats again within this many minutes explodes. 0 turns it off.", nil, {
	data = {min = 0, max = 240},
	category = "Electrical Department"
})

ix.config.Add("electricalReactorHealth", 2000, "How much damage from weapons a reactor takes before it explodes. 0 makes it indestructible.", nil, {
	data = {min = 0, max = 20000},
	category = "Electrical Department"
})

ix.config.Add("electricalGasReactorOutput", 300, "The highest output of a gas reactor in kilowatts.", nil, {
	data = {min = 50, max = 5000},
	category = "Electrical Department"
})

ix.config.Add("electricalGasBottleTime", 45, "How many minutes a gas bottle lasts with the gas valve fully open. Storage tanks hold ten bottles.", nil, {
	data = {min = 1, max = 1440},
	category = "Electrical Department"
})

ix.config.Add("electricalGasTankHealth", 80, "How much damage from weapons and fire a gas bottle takes before it explodes, storage tanks take five times as much. 0 makes them indestructible.", nil, {
	data = {min = 0, max = 5000},
	category = "Electrical Department"
})

ix.config.Add("electricalGasExplosion", 100, "How strong the explosions of gas tanks are, in percent.", nil, {
	data = {min = 10, max = 300},
	category = "Electrical Department"
})

ix.config.Add("electricalWoodGeneratorOutput", 100, "The highest output of a wood generator in kilowatts.", nil, {
	data = {min = 10, max = 5000},
	category = "Electrical Department"
})

ix.config.Add("electricalWoodTime", 3, "How many minutes a piece of wood lasts in a wood generator with the draught fully open. It holds 20 pieces.", nil, {
	data = {min = 1, max = 240},
	category = "Electrical Department"
})

ix.config.Add("electricalFuelTime", 180, "How many minutes a fuel rod lasts at full power.", nil, {
	data = {min = 5, max = 1440},
	category = "Electrical Department"
})

ix.config.Add("electricalBatteryCapacity", 20, "How many kilowatt hours a battery array holds. 20 is 12 minutes of 100 kW.", nil, {
	data = {min = 1, max = 500},
	category = "Electrical Department"
})

ix.config.Add("electricalBatteryWear", 25, "How many percent of its condition a battery array loses every hour.", nil, {
	data = {min = 0, max = 500},
	category = "Electrical Department"
})

ix.config.Add("electricalJunctionFaultTime", 10, "How many minutes apart junction boxes break on average, for the whole facility. 0 turns it off.", nil, {
	data = {min = 0, max = 600},
	category = "Electrical Department"
})

ix.config.Add("electricalWireFaultTime", 25, "How many minutes apart wires break on average, for the whole facility. 0 turns it off.", nil, {
	data = {min = 0, max = 600},
	category = "Electrical Department"
})

ix.config.Add("electricalShockDamage", 15, "Damage from repairing a junction box without switching it off first.", nil, {
	data = {min = 0, max = 100},
	category = "Electrical Department"
})

ix.config.Add("electricalWireMaxLength", 60, "The longest a single wire can be, in metres.", nil, {
	data = {min = 5, max = 500},
	category = "Electrical Department"
})

-- Models are only used for newly spawned entities.
for key, info in pairs({
	electricalReactorModel = {"models/signalis_rp/reactor.mdl", "reactors"},
	electricalGasReactorModel = {"models/signalis_rp/gas_reactor.mdl", "gas reactors"},
	electricalWoodGeneratorModel = {"models/signalis_rp/wood_generator.mdl", "wood generators"},
	electricalGasTankModel = {"models/signalis_rp/gas_tank.mdl", "gas bottles"},
	electricalGasStorageModel = {PLUGIN.storageModel, "gas storage tanks"},
	electricalBatteryModel = {"models/signalis_rp/battery_array.mdl", "battery arrays"},
	electricalJunctionModel = {"models/signalis_rp/junction_box.mdl", "junction boxes"},
	electricalLampModel = {"models/signalis_rp/cage_lamp.mdl", "wired lamps"},
	electricalAlarmModel = {"models/signalis_rp/alarm.mdl", "alarms"},
	electricalTerminalModel = {"models/pult/sig_pult.mdl", "communication terminals"}
}) do
	ix.config.Add(key, info[1], "The model of newly spawned " .. info[2] .. ".", nil, {
		category = "Electrical Department"
	})
end

ix.util.Include("sv_simulation.lua")
ix.util.Include("sv_plugin.lua")
ix.util.Include("sv_wires.lua")
ix.util.Include("sv_actions.lua")
ix.util.Include("sv_gas.lua")
ix.util.Include("sv_wood.lua")
ix.util.Include("sv_terminals.lua")
ix.util.Include("cl_effects.lua")
ix.util.Include("cl_wires.lua")
ix.util.Include("cl_panels.lua")
ix.util.Include("cl_gas.lua")
ix.util.Include("cl_wood.lua")
ix.util.Include("cl_terminals.lua")
