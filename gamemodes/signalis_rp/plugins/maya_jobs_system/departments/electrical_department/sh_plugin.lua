local PLUGIN = PLUGIN

PLUGIN.name = "Electrical department"
PLUGIN.author = "Maya"
PLUGIN.description = "A reactor, backup batteries, junction boxes and wires that the electrical department keeps running."

PLUGIN.department = "electrical_department"

-- Kilowatts used by machines from other plugins once they are wired to a junction box. Machines that aren't wired to
-- anything always work, so maps without a power grid behave the way they did before.
PLUGIN.machines = {
	ix_vendingmachine = 10,
	ix_rationdispenser = 15,
	ix_wage_terminal = 5,
	ix_wage_personnel_terminal = 5,
	ix_writing_photocopier = 10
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

PLUGIN.useDistance = 128
PLUGIN.maxWirePoints = 24
PLUGIN.maxMessageLength = 300

function PLUGIN:UnitsToMetres(units)
	return units * 0.01905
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

function PLUGIN:CanUseAction(client, entity, action)
	if (entity.CanOperate and !wireActions[action]) then
		return entity:CanOperate(client, action)
	end

	return self:IsElectrician(client)
end

-- Machines that only need power once they are wired up
function PLUGIN:WorksUnwired(entity)
	return !entity.powerKind or entity.powerKind == "terminal" or entity.powerKind == "machine"
end

function PLUGIN:IsInReach(client, entity)
	local position = client:EyePos()

	return entity:NearestPoint(position):DistToSqr(position) <= self.useDistance * self.useDistance
end

ix.config.Add("electricalRequireJob", true, "Whether only the electrical department (and staff) can operate and repair the power grid.", nil, {
	category = "Electrical Department"
})

ix.config.Add("electricalMinWorkers", 1, "Nothing breaks and no fuel is used while fewer electrical workers than this are online.", nil, {
	data = {min = 0, max = 20},
	category = "Electrical Department"
})

ix.config.Add("electricalReactorOutput", 500, "The highest output of a reactor in kilowatts.", nil, {
	data = {min = 50, max = 5000},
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
	electricalBatteryModel = {"models/signalis_rp/battery_array.mdl", "battery arrays"},
	electricalJunctionModel = {"models/signalis_rp/junction_box.mdl", "junction boxes"},
	electricalLampModel = {"models/signalis_rp/cage_lamp.mdl", "wired lamps"},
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
ix.util.Include("sv_terminals.lua")
ix.util.Include("cl_effects.lua")
ix.util.Include("cl_wires.lua")
ix.util.Include("cl_panels.lua")
ix.util.Include("cl_terminals.lua")
