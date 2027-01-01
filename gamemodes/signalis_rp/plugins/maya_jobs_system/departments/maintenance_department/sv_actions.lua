local PLUGIN = PLUGIN

-- What the buttons of the machines do. The electrical department's code checks who presses them and how far away they are.
local ELECTRICAL = ix.plugin.Get("electrical_department")

local WRENCH = "wrench_socket"
local SWITCH_SOUND = "buttons/lever7.wav"
local SERVICE_TIME = 15
local CLEAN_TIME = 12
local REPLACE_TIME = 5

local machine = {}

local function IsSwitchedOff(client, entity)
	if (entity:GetEnabled()) then
		client:NotifyLocalized("maintSwitchOff")
		return false
	end

	return true
end

function machine.toggle(client, entity)
	entity:SetEnabled(!entity:GetEnabled())
	entity:EmitSound(SWITCH_SOUND, 70)
end

function machine.repair(client, entity)
	local index, fault = entity:GetFault(), PLUGIN:GetFault(entity)

	if (!fault) then return end

	ELECTRICAL.DoTimed(client, entity, "maintAction_" .. fault.id, fault.time, function()
		return entity:GetFault() == index and IsSwitchedOff(client, entity)
			and (!fault.item or ELECTRICAL.NeedItem(client, fault.item) != false)
	end, function()
		if (fault.bUsed) then
			ELECTRICAL.NeedItem(client, fault.item):Remove()
		end

		entity:SetFault(0)
	end)
end

function machine.service(client, entity)
	if (ix.config.Get("maintenanceNoManualRepair")) then
		client:NotifyLocalized("powerNoManualRepair")
		return
	end

	ELECTRICAL.DoTimed(client, entity, "maintActionService", SERVICE_TIME, function()
		return entity:GetCondition() < 100 and IsSwitchedOff(client, entity)
			and ELECTRICAL.NeedItem(client, WRENCH) != false
	end, function()
		entity:SetCondition(100)
	end)
end

function machine.cleanFilter(client, entity)
	if (!entity.filterItem) then return end

	ELECTRICAL.DoTimed(client, entity, "maintActionClean", CLEAN_TIME, function()
		return entity:GetFilter() < PLUGIN.cleanedFilter and IsSwitchedOff(client, entity)
	end, function()
		entity:SetFilter(PLUGIN.cleanedFilter)
	end)
end

function machine.replaceFilter(client, entity)
	if (!entity.filterItem) then return end

	ELECTRICAL.DoTimed(client, entity, "maintActionReplace", REPLACE_TIME, function()
		return entity:GetFilter() < 100 and IsSwitchedOff(client, entity)
			and ELECTRICAL.NeedItem(client, entity.filterItem) != false
	end, function()
		ELECTRICAL.NeedItem(client, entity.filterItem):Remove()
		entity:SetFilter(100)
	end)
end

function machine.heat(client, entity, value)
	if (entity.SetHeat) then
		entity:SetHeat(ELECTRICAL.ToNumber(value, 0, 100) or entity:GetHeat())
	end
end

for _, class in ipairs({"ix_oxygen_generator", "ix_ventilation_unit", "ix_water_treatment", "ix_water_boiler",
	"ix_facility_heater"}) do
	ELECTRICAL.actions[class] = machine
end
