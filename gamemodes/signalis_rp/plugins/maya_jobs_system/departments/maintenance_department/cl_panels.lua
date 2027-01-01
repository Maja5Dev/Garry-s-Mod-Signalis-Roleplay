local PLUGIN = PLUGIN

local COLOR_GOOD = Color(80, 150, 80)
local COLOR_BAD = Color(200, 38, 19)

-- The windows of the machines. The window itself, with the name and the wires, is the electrical department's.
local builders = ix.plugin.Get("electrical_department").panelBuilders

local function Percent(value, limit)
	return math.Round(value) .. "%", value / 100, value < limit and COLOR_BAD or COLOR_GOOD
end

local facilityReadings = {}

function facilityReadings.oxygen(panel)
	panel:AddReading("maintUIAir", function()
		return Percent(PLUGIN:GetAir(), PLUGIN.airStale)
	end)
end

facilityReadings.ventilation = facilityReadings.oxygen

function facilityReadings.treatment(panel)
	panel:AddReading("maintUIWater", function()
		return Percent(PLUGIN:GetWaterFlow(), PLUGIN.waterMin)
	end)
end

function facilityReadings.boiler(panel, entity)
	panel:AddReading("maintUIBoiler", function()
		local temperature = entity:GetTemperature()
		local bGood = temperature >= PLUGIN.boilerGoodMin and temperature <= PLUGIN.boilerGoodMax

		return math.Round(temperature) .. " °C", temperature / PLUGIN.boilerBlow,
			temperature > PLUGIN.boilerGoodMax and COLOR_BAD or bGood and COLOR_GOOD or nil
	end, PLUGIN.boilerGoodMin / PLUGIN.boilerBlow, PLUGIN.boilerGoodMax / PLUGIN.boilerBlow)

	facilityReadings.treatment(panel)

	panel:AddReading("maintUIWaterTemperature", function()
		return PLUGIN:GetWaterTemperature() .. " °C"
	end)

	if (PLUGIN:CanMaintain(LocalPlayer())) then
		panel:AddSlider("maintUIHeat", "maintUIHeatHint", "heat", entity:GetHeat(), 100)
	end
end

function facilityReadings.heater(panel)
	panel:AddReading("maintUITemperature", function()
		return PLUGIN:GetTemperature() .. " °C"
	end)
end

local function BuildMachine(panel, entity)
	panel:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)

	facilityReadings[entity.machineKind](panel, entity)

	panel:AddReading("powerUICondition", function()
		return Percent(entity:GetCondition(), PLUGIN.wornCondition)
	end)

	if (entity.filterItem) then
		panel:AddReading("maintUIFilter", function()
			return Percent(entity:GetFilter(), PLUGIN.cloggedFilter)
		end)
	end

	panel:AddButton(nil, "toggle", nil, function()
		return L(entity:GetEnabled() and "powerUISwitchOff" or "powerUISwitchOn"), true
	end)

	-- Everything else is only possible while it's switched off
	panel:AddButton(nil, "repair", nil, function()
		local fault = PLUGIN:GetFault(entity)

		return fault and L("maintRepair_" .. fault.id) or L("powerUINoFault"), fault != nil and !entity:GetEnabled()
	end, true)

	panel:AddButton(nil, "service", nil, function()
		local bOff = ix.config.Get("maintenanceNoManualRepair")

		return L(bOff and "powerUINoManualRepair" or "maintUIService"),
			!bOff and entity:GetCondition() < 100 and !entity:GetEnabled()
	end, true)

	if (entity.filterItem) then
		panel:AddButton(nil, "cleanFilter", nil, function()
			return L("maintUIClean", PLUGIN.cleanedFilter),
				entity:GetFilter() < PLUGIN.cleanedFilter and !entity:GetEnabled()
		end, true)

		panel:AddButton(nil, "replaceFilter", nil, function()
			return L("maintUIReplace"), entity:GetFilter() < 100 and !entity:GetEnabled()
		end, true)
	end

	panel:AddText(L("maintUISwitchOffHint"))
end

for _, class in ipairs({"ix_oxygen_generator", "ix_ventilation_unit", "ix_water_treatment", "ix_water_boiler",
	"ix_facility_heater"}) do
	builders[class] = BuildMachine
end
