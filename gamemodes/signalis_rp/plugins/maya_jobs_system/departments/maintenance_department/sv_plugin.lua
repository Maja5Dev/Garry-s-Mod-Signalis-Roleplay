local PLUGIN = PLUGIN

local TICK = 1
local EFFECT_DELAY = 5
local STATUS_TIME = EFFECT_DELAY * 2 -- statuses from the surroundings end this soon after things are fine again
local COLD_WATER_TIME = 120
local STEAM_SOUND = "eternalis/environment/ambience/oneshots/steam_burst.wav"

PLUGIN.machines = PLUGIN.machines or {}
PLUGIN.state = PLUGIN.state or {air = 100, temperature = PLUGIN.temperatureNormal, water = 100,
	waterTemperature = PLUGIN.waterWarm}
PLUGIN.levels = PLUGIN.levels or {}

local function GetElectrical()
	return ix.plugin.Get("electrical_department")
end

function PLUGIN:AddMachine(entity)
	self.machines[#self.machines + 1] = entity
end

function PLUGIN:EntityRemoved(entity)
	if (entity.machineKind) then
		table.RemoveByValue(self.machines, entity)
	end
end

-- Shows up on the maintenance department's communication terminals
function PLUGIN:Alert(phrase, ...)
	GetElectrical():AddMessage({to = self.department, phrase = phrase, arguments = {...}})
end

function PLUGIN:GetWorkerCount()
	local count = 0

	for _, client in ipairs(player.GetAll()) do
		local character = client:GetCharacter()

		if (character and self.machineJobs[character:GetJob()]) then
			count = count + 1
		end
	end

	return count
end

function PLUGIN:GetMachine(entity)
	return {
		entity = entity,
		kind = entity.machineKind,
		enabled = entity:GetEnabled(),
		powered = GetElectrical():IsPowered(entity),
		fault = entity:GetFault(),
		condition = entity:GetCondition(),
		filter = entity.filterItem and entity:GetFilter(),
		heat = entity.GetHeat and entity:GetHeat(),
		temperature = entity.GetTemperature and entity:GetTemperature()
	}
end

function PLUGIN:BreakMachine(entity, fault)
	entity:SetFault(fault)

	if (entity.machineKind == "boiler" and fault == self.FAULT_VALVE) then
		entity:EmitSound(STEAM_SOUND, 80)
	else
		GetElectrical():Spark(entity:WorldSpaceCenter())
	end

	self:Alert("maintAlert_" .. self:GetFault(entity).id, GetElectrical():GetNodeName(entity))
end

-- One roll for the whole facility, so a bigger map doesn't mean more broken machines. Worn out ones break twice as often.
function PLUGIN:UpdateFaults(machines, seconds)
	local minutes = ix.config.Get("maintenanceFaultTime")
	local running = {}

	for _, machine in ipairs(machines) do
		if (self:GetMachineOutput(machine) > 0) then
			running[#running + 1] = machine
		end
	end

	if (minutes <= 0 or #running == 0) then return end

	local machine = running[math.random(#running)]
	local multiplier = machine.condition < self.wornCondition and 2 or 1

	if (math.random() < seconds / (minutes * 60) * multiplier) then
		self:BreakMachine(machine.entity, math.random(#self.faults[machine.kind]))
	end
end

local function WarnBelow(phrase, entity, limit, before, after)
	if (before >= limit and after < limit) then
		PLUGIN:Alert(phrase, GetElectrical():GetNodeName(entity))
	end
end

function PLUGIN:UpdateMachines(machines, seconds)
	local wear = ix.config.Get("maintenanceWear")
	local filterWear = ix.config.Get("maintenanceFilterWear") * (1 + self:GetDirtShare())

	for _, machine in ipairs(machines) do
		local entity = machine.entity

		if (machine.kind == "boiler") then
			if (self:StepBoiler(machine, self.state.water, seconds)) then
				self:BreakMachine(entity, self.FAULT_VALVE)
			end

			entity:SetTemperature(machine.temperature)
		end

		if (self.bWorked) then
			local condition, filter = machine.condition, machine.filter

			self:WearMachine(machine, seconds, wear, filterWear)
			entity:SetCondition(machine.condition)
			WarnBelow("maintAlertWorn", entity, self.wornCondition, condition, machine.condition)

			if (filter) then
				entity:SetFilter(machine.filter)
				WarnBelow("maintAlertFilter", entity, self.cloggedFilter, filter, machine.filter)
			end
		end
	end
end

-- Tells the department when something about the facility gets worse
function PLUGIN:UpdateLevels()
	local levels = {
		Air = self:GetAirLevel(self.state.air),
		Cold = self:GetColdLevel(self.state.temperature),
		Water = self.state.water < self.waterMin and 1 or 0,
		WaterCold = self.state.waterTemperature < self.waterCold and 1 or 0
	}

	for name, level in pairs(levels) do
		if (level > (self.levels[name] or 0)) then
			self:Alert("maintAlert" .. name .. level)
		end
	end

	self.levels = levels
end

-- What the status monitors show. Clients don't know about machines that are far away from them, so they get told.
function PLUGIN:UpdateBoard()
	local electrical = GetElectrical()
	local faults, parts = {}, {}

	local function Add(entity, phrase)
		faults[#faults + 1] = {electrical:GetNodeName(entity), phrase}
		parts[#parts + 1] = electrical:GetNodeName(entity) .. " " .. phrase
	end

	for _, entity in ipairs(electrical.nodes) do
		if (!IsValid(entity)) then continue end

		if (entity.machineKind) then
			local fault = self:GetFault(entity)

			if (fault) then
				Add(entity, "maintFault_" .. fault.id)
			elseif (!electrical:IsPowered(entity)) then
				Add(entity, "powerOff")
			elseif (!entity:GetEnabled()) then
				Add(entity, "powerSwitchedOff")
			end
		elseif (entity.powerKind == "junction" and entity:GetFault() != electrical.FAULT_NONE) then
			Add(entity, "powerFault" .. entity:GetFault())
		elseif (entity.powerKind == "battery" and entity:GetCondition() < electrical.batteryMinCondition) then
			Add(entity, "powerFailed")
		elseif (entity.powerKind == "reactor" and !entity:GetEnabled()) then
			Add(entity, "powerOffline")
		end
	end

	local supply, demand = math.Round(electrical.supply or 0), math.Round(electrical.demand or 0)
	local text = supply .. " " .. demand .. " " .. table.concat(parts, ",")

	if (self.sentBoard != text) then
		self.sentBoard = text
		SetNetVar("facilityBoard", {supply = supply, demand = demand, faults = faults})
	end
end

function PLUGIN:UpdateFacility(seconds)
	local machines = {}

	for _, entity in ipairs(self.machines) do
		if (IsValid(entity)) then
			machines[#machines + 1] = self:GetMachine(entity)
		end
	end

	self.bWorked = self:GetWorkerCount() >= ix.config.Get("maintenanceMinWorkers")
	self:UpdateMachines(machines, seconds)

	-- Nobody should suffocate because the last mechanic went to bed
	self:StepFacility(self.state, self.bWorked and machines or {}, seconds,
		ix.config.Get("maintenanceDriftTime") * 60, ix.config.Get("maintenanceOutsideTemperature"))

	SetNetVar("facilityAir", math.Round(self.state.air))
	SetNetVar("facilityTemperature", math.Round(self.state.temperature))
	SetNetVar("facilityWater", math.Round(self.state.water))
	SetNetVar("facilityWaterTemperature", math.Round(self.state.waterTemperature))

	self:UpdateLevels()

	if (self.bWorked) then
		self:UpdateFaults(machines, seconds)
	end

	self:UpdateBoard()
end

-- Air and heating are only for people who are indoors
function PLUGIN:IsInside(client)
	return !util.TraceLine({
		start = client:EyePos(),
		endpos = client:EyePos() + Vector(0, 0, 32768),
		mask = MASK_SOLID_BRUSHONLY
	}).HitSky
end

function PLUGIN:CanBeAffected(client)
	local team = client:Team()

	return client:GetCharacter() and client:Alive() and client:GetMoveType() != MOVETYPE_NOCLIP
		and team != FACTION_STAFF and team != FACTION_ADMIN
end

-- Does nothing while the healing system is turned off
function PLUGIN:GiveStatus(client, status, time, reason)
	if (client.GiveHealthStatus and ix.config.Get("AdvancedHealingSystemEnabled", true)) then
		client:GiveHealthStatus(status, time, nil, nil, {reason})
	end
end

function PLUGIN:ChillWithWater(client)
	client:NotifyLocalized("maintWaterFreezing")
	self:GiveStatus(client, "chilled", COLD_WATER_TIME, "maintReasonWater")
end

function PLUGIN:UpdateEffects()
	local bEnabled = ix.config.Get("maintenanceEffects")
	local air = bEnabled and self:GetAirLevel(self.state.air) or 0
	local cold = bEnabled and self:GetColdLevel(self.state.temperature) or 0

	for _, client in ipairs(player.GetAll()) do
		local bAffected = (air > 0 or cold > 0) and self:CanBeAffected(client) and self:IsInside(client)

		if (bAffected and air > 0) then
			self:GiveStatus(client, air == 2 and "oxygen_low" or "stale_air", STATUS_TIME, "maintReasonAir")
		end

		if (bAffected and cold > 0) then
			self:GiveStatus(client, cold == 2 and "freezing" or "chilled", STATUS_TIME, "maintReasonCold")
		end

		-- Shows the vignette of maya_cold_status.lua
		local bCold = bAffected and cold > 0 or false

		if ((client.ixFacilityCold or false) != bCold) then
			client.ixFacilityCold = bCold
			client:SetLocalVar("facilityCold", bCold)
		end
	end
end

timer.Create("ixMaintenanceFacility", TICK, 0, function()
	if (PLUGIN.bLoaded) then
		PLUGIN:UpdateFacility(TICK)
	end
end)

timer.Create("ixMaintenanceEffects", EFFECT_DELAY, 0, function()
	if (PLUGIN.bLoaded) then
		PLUGIN:UpdateEffects()
	end
end)

function PLUGIN:BuildTerminalReport(department, report)
	if (department != self.department) then return end

	local function Add(phrase, arguments, bAlert)
		report[#report + 1] = {phrase = phrase, arguments = arguments, bAlert = bAlert}
	end

	report[#report + 1] = {phrase = "maintReport", bTitle = true}
	Add("maintReportAir", {self:GetAir()}, self:GetAirLevel(self.state.air) > 0)
	Add("maintReportTemperature", {self:GetTemperature()}, self:GetColdLevel(self.state.temperature) > 0)
	Add("maintReportWater", {self:GetWaterFlow(), self:GetWaterTemperature()}, !self:HasWater() or self:IsWaterCold())
	Add("maintReportDirt", {table.Count(self.dirt)})

	for _, entity in ipairs(self.machines) do
		if (!IsValid(entity)) then continue end

		local name = {GetElectrical():GetNodeName(entity)}
		local fault = self:GetFault(entity)

		if (fault) then
			Add("maintAlert_" .. fault.id, name, true)
		elseif (!GetElectrical():IsPowered(entity)) then
			Add("maintReportNoPower", name, true)
		elseif (!entity:GetEnabled()) then
			Add("maintReportOff", name, true)
		end

		if (entity:GetCondition() < self.wornCondition) then
			Add("maintAlertWorn", name, true)
		end

		if (entity.filterItem and entity:GetFilter() < self.cloggedFilter) then
			Add("maintAlertFilter", name, true)
		end
	end
end

-- The machines themselves are saved by the electrical department
function PLUGIN:SaveData()
	if (!self.bLoaded) then return end

	self:SetData({
		air = self.state.air,
		temperature = self.state.temperature,
		dirt = self:GetDirtData()
	})
end

function PLUGIN:LoadData()
	local data = self:GetData({})

	self.bLoaded = false
	self.state.air = data.air or 100
	self.state.temperature = data.temperature or self.temperatureNormal
	self:LoadDirtData(data.dirt or {})
end

function PLUGIN:PostLoadData()
	self.bLoaded = true
end
