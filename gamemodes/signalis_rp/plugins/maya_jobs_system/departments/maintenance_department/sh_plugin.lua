local PLUGIN = PLUGIN

PLUGIN.name = "Maintenance department"
PLUGIN.author = "Maya"
PLUGIN.description = "Air, water and heating machines that mechanics keep running, and dirt that janitors sweep up."

PLUGIN.department = "maintenance_department"

-- The machines are saved, wired up and opened by the electrical department's code, see ix_maintenance_base.
-- Janitors keep the place tidy, the machines are for these jobs.
PLUGIN.machineJobs = {
	head_of_maintenance_department = true,
	mechanic = true
}

local WRENCH = "wrench_socket"
local FUSE = "fuse"

-- What can go wrong with each kind of machine. The numbers of these are networked and saved, so new ones go at the end.
-- Items with bUsed are used up by the repair. Without an item it's done by hand. The effect is what can be seen
-- coming out of the machine, see cl_effects.lua of the electrical department.
PLUGIN.faults = {
	oxygen = {
		{id = "leak", item = WRENCH, time = 8, effect = "steam"},
		{id = "cell", item = FUSE, bUsed = true, time = 6, effect = "sparks"}
	},
	ventilation = {
		{id = "jam", time = 10, effect = "smoke"},
		{id = "belt", item = WRENCH, time = 8, effect = "smoke"}
	},
	treatment = {
		{id = "clog", time = 10, effect = "smoke"},
		{id = "leak", item = WRENCH, time = 8, effect = "water"}
	},
	boiler = {
		{id = "valve", item = WRENCH, time = 10, effect = "steam"}, -- also happens whenever it gets too hot
		{id = "burner", item = FUSE, bUsed = true, time = 6, effect = "smoke"}
	},
	heater = {
		{id = "element", item = FUSE, bUsed = true, time = 6, effect = "sparks"},
		{id = "leak", item = WRENCH, time = 8, effect = "water"}
	}
}

PLUGIN.FAULT_VALVE = 1

PLUGIN.wornCondition = 50 -- machines get weaker and break more often below this
PLUGIN.cloggedFilter = 30 -- and let less through below this
PLUGIN.cleanedFilter = 60 -- how good a filter gets from cleaning it, only a new one is better

PLUGIN.airStale = 50
PLUGIN.airLow = 25
PLUGIN.waterMin = 20 -- taps run dry below this
PLUGIN.temperatureNormal = 21
PLUGIN.temperatureCold = 10
PLUGIN.temperatureFreezing = 0

PLUGIN.waterCold = 35 -- water below this is unpleasant
PLUGIN.waterWarm = 60
PLUGIN.boilerGoodMin = 50
PLUGIN.boilerGoodMax = 80
PLUGIN.boilerBlow = 95

PLUGIN.dirtLevels = 3

function PLUGIN:CanMaintain(client)
	local character = client:GetCharacter()

	if (!character) then
		return false
	end

	if (client:IsStaff() or !ix.config.Get("maintenanceRequireJob") or !ix.config.Get("JobsSystemEnabled", true)) then
		return true
	end

	return self.machineJobs[character:GetJob()] == true
end

function PLUGIN:GetFault(entity)
	return self.faults[entity.machineKind][entity:GetFault()]
end

-- The state of the facility, on the server and on every client. A system without any machines on the map is always fine.
function PLUGIN:GetAir()
	return GetNetVar("facilityAir", 100)
end

function PLUGIN:GetTemperature()
	return GetNetVar("facilityTemperature", self.temperatureNormal)
end

function PLUGIN:GetWaterFlow()
	return GetNetVar("facilityWater", 100)
end

function PLUGIN:GetWaterTemperature()
	return GetNetVar("facilityWaterTemperature", self.waterWarm)
end

function PLUGIN:HasWater()
	return self:GetWaterFlow() >= self.waterMin
end

function PLUGIN:IsWaterCold()
	return self:GetWaterTemperature() < self.waterCold
end

-- 0 is fine, 2 is the worst
function PLUGIN:GetAirLevel(air)
	return air < self.airLow and 2 or air < self.airStale and 1 or 0
end

function PLUGIN:GetColdLevel(temperature)
	return temperature < self.temperatureFreezing and 2 or temperature < self.temperatureCold and 1 or 0
end

local CATEGORY = "Maintenance Department"

ix.config.Add("maintenanceRequireJob", true, "Whether only mechanics, the head of maintenance and staff can operate and repair the machines.", nil, {
	category = CATEGORY
})

ix.config.Add("maintenanceNoManualRepair", false, "Players cannot repair the condition of a system manually, only admins can change it. Faults can still be repaired and filters replaced.", nil, {
	category = CATEGORY
})

ix.config.Add("maintenanceMinWorkers", 1, "While fewer mechanics than this are online nothing wears out or breaks, and the facility stays warm and full of air no matter what state the machines are in.", nil, {
	data = {min = 0, max = 20},
	category = CATEGORY
})

ix.config.Add("maintenanceEffects", true, "Whether bad air and cold do anything to characters.", nil, {
	category = CATEGORY
})

ix.config.Add("maintenanceDriftTime", 20, "How many minutes the air lasts, and the warmth takes to go away, once every machine for it has stopped. It comes back three times faster.", nil, {
	data = {min = 1, max = 240},
	category = CATEGORY
})

ix.config.Add("maintenanceOutsideTemperature", -20, "How cold the facility gets without heating, in °C.", nil, {
	data = {min = -100, max = 21},
	category = CATEGORY
})

ix.config.Add("maintenanceWear", 25, "How many percent of its condition a running machine loses every hour.", nil, {
	data = {min = 0, max = 500},
	category = CATEGORY
})

ix.config.Add("maintenanceFilterWear", 40, "How many percent of a filter are used up every hour. Up to twice as fast while the floors are dirty.", nil, {
	data = {min = 0, max = 500},
	category = CATEGORY
})

ix.config.Add("maintenanceFaultTime", 12, "How many minutes apart machines break on average, for the whole facility. 0 turns it off.", nil, {
	data = {min = 0, max = 600},
	category = CATEGORY
})

ix.config.Add("maintenanceDirtEnabled", true, "Whether floors get dirty where people walk a lot.", nil, {
	category = CATEGORY
})

ix.config.Add("maintenanceDirtPasses", 50, "How many times people have to walk over the same bit of floor before it gets dirtier.", nil, {
	data = {min = 1, max = 1000},
	category = CATEGORY
})

ix.config.Add("maintenanceDirtMax", 100, "The most dirty spots there can be at once.", nil, {
	data = {min = 0, max = 300},
	category = CATEGORY
})

-- Models are only used for newly spawned entities.
for key, info in pairs({
	maintenanceOxygenModel = {"models/signalis_rp/oxygen_generator.mdl", "oxygen generators"},
	maintenanceVentilationModel = {"models/signalis_rp/ventilation_unit.mdl", "ventilation units"},
	maintenanceTreatmentModel = {"models/signalis_rp/water_treatment.mdl", "water treatment units"},
	maintenanceBoilerModel = {"models/signalis_rp/water_boiler.mdl", "water boilers"},
	maintenanceHeaterModel = {"models/signalis_rp/heater.mdl", "heaters"},
	maintenanceSinkModel = {"models/signalis_rp/sink.mdl", "sinks"},
	maintenanceShowerModel = {"models/signalis_rp/shower.mdl", "showers"},
	maintenanceMonitorModel = {"models/signalis_rp/status_monitor.mdl", "status monitors"}
}) do
	ix.config.Add(key, info[1], "The model of newly spawned " .. info[2] .. ".", nil, {
		category = CATEGORY
	})
end

ix.command.Add("DirtClear", {
	description = "@cmdDirtClear",
	adminOnly = true,
	OnRun = function(self, client)
		PLUGIN:ClearDirt()

		return "@maintDirtCleared"
	end
})

ix.util.Include("sv_simulation.lua")
ix.util.Include("sv_plugin.lua")
ix.util.Include("sv_actions.lua")
ix.util.Include("sv_dirt.lua")
ix.util.Include("cl_panels.lua")
ix.util.Include("cl_dirt.lua")
