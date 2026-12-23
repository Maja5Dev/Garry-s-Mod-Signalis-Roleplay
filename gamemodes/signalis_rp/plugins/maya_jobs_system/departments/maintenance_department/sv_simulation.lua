local PLUGIN = PLUGIN

-- The rules of the machines and the facility. Nothing in here touches entities, sv_plugin.lua copies the values in and out.

local MAINS_TEMPERATURE = 10 -- of water that nobody heated
local BOILER_COOLING = 1 / 120 -- share of the heat lost every second at full water flow
local BOILER_HEATING = 110 * BOILER_COOLING -- half heat settles at 65 °C, with fresh water flowing through
local RECOVERY = 3

-- How much of its job a machine does, from 0 to 1
function PLUGIN:GetMachineOutput(machine)
	if (!machine.enabled or !machine.powered or machine.fault != 0) then
		return 0
	end

	local output = math.min(1, machine.condition / self.wornCondition)

	if (machine.filter) then
		output = output * math.min(1, machine.filter / self.cloggedFilter)
	end

	return output
end

-- Returns true if it got so hot that the safety valve blew. Without fresh water going through, a boiler heats up much more.
function PLUGIN:StepBoiler(machine, waterFlow, seconds)
	local heating = BOILER_HEATING * machine.heat / 100 * self:GetMachineOutput(machine)
	local cooling = BOILER_COOLING * (0.3 + 0.7 * waterFlow / 100) * (machine.temperature - MAINS_TEMPERATURE)

	machine.temperature = machine.temperature + (heating - cooling) * seconds

	if (machine.temperature >= self.boilerBlow and machine.fault == 0) then
		machine.fault = self.FAULT_VALVE

		return true
	end
end

function PLUGIN:WearMachine(machine, seconds, wear, filterWear)
	if (self:GetMachineOutput(machine) <= 0) then return end

	machine.condition = math.max(0, machine.condition - wear * seconds / 3600)

	if (machine.filter) then
		machine.filter = math.max(0, machine.filter - filterWear * seconds / 3600)
	end
end

local function Drift(value, target, perSecond, seconds)
	return math.Approach(value, target, perSecond * (target > value and RECOVERY or 1) * seconds)
end

-- Moves the air, water and temperature of the facility forward in time. Every machine carries an equal share of its
-- system, so with three heaters losing one costs a third of the heating.
function PLUGIN:StepFacility(state, machines, seconds, driftSeconds, outside)
	local totals, counts = {}, {}
	local boilerTemperature = 0

	for _, machine in ipairs(machines) do
		local kind = machine.kind

		totals[kind] = (totals[kind] or 0) + self:GetMachineOutput(machine)
		counts[kind] = (counts[kind] or 0) + 1

		if (kind == "boiler") then
			boilerTemperature = boilerTemperature + machine.temperature
		end
	end

	local function Share(kind)
		return counts[kind] and totals[kind] / counts[kind] or 1
	end

	-- Oxygen that isn't spread around doesn't help anyone, and neither do fans without oxygen
	local air = 100 * Share("oxygen") * Share("ventilation")
	local temperature = outside + (self.temperatureNormal - outside) * Share("heater")

	state.air = Drift(state.air, air, 100 / driftSeconds, seconds)
	state.temperature = Drift(state.temperature, temperature, (self.temperatureNormal - outside) / driftSeconds, seconds)
	state.water = 100 * Share("treatment")
	state.waterTemperature = counts.boiler and boilerTemperature / counts.boiler or self.waterWarm
end

-- 0 is fine, 2 is the worst
function PLUGIN:GetAirLevel(air)
	return air < self.airLow and 2 or air < self.airStale and 1 or 0
end

function PLUGIN:GetColdLevel(temperature)
	return temperature < self.temperatureFreezing and 2 or temperature < self.temperatureCold and 1 or 0
end
