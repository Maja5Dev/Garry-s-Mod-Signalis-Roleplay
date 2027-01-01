local PLUGIN = PLUGIN

local COLOR_GOOD = Color(80, 150, 80)
local COLOR_BAD = Color(200, 38, 19)

local MAX_TEMPERATURE = 620
local MIN_DRAUGHT = 10

function PLUGIN.panelBuilders.ix_wood_generator(self, entity)
	self:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)

	self:AddReading("powerUITemperature", function()
		return math.Round(entity:GetTemperature()) .. " °C", entity:GetTemperature() / MAX_TEMPERATURE
	end)

	self:AddReading("powerUIOutput", function()
		return math.Round(entity:GetOutput()) .. " kW", entity:GetOutput() / ix.config.Get("electricalWoodGeneratorOutput")
	end)

	self:AddReading("powerUIDemand", function()
		return math.Round(entity:GetDemand()) .. " kW", entity:GetDemand() / ix.config.Get("electricalWoodGeneratorOutput")
	end)

	self:AddReading("powerUIWood", function()
		local wood = entity:GetWood()
		local fraction = wood / PLUGIN.woodCapacity
		local text = string.format("%d / %d", math.ceil(wood), PLUGIN.woodCapacity)

		if (entity:GetEnabled() and wood > 0) then
			if (entity:GetFuelPaused()) then
				text = L("powerUIRodPaused", text)
			else
				text = L("powerUIRodTime", text,
					string.NiceTime(wood * ix.config.Get("electricalWoodTime") * 60 / (entity:GetDraught() / 100)))
			end
		end

		return text, fraction, fraction < 0.3 and COLOR_BAD or COLOR_GOOD
	end)

	self:AddReading("powerUIAsh", function()
		local ash = entity:GetAsh()

		return math.Round(ash) .. "%", ash / 100, ash > PLUGIN.woodAshLimit and COLOR_BAD or COLOR_GOOD
	end)

	self:AddSlider("powerUIDraught", "powerUIDraughtHint", "draught", entity:GetDraught(), 100):SetMin(MIN_DRAUGHT)

	self:AddButton(nil, "toggle", nil, function()
		return L(entity:GetEnabled() and "powerUIFireOut" or "powerUIFireLight"), true
	end)

	self:AddButton(nil, "addWood", nil, function()
		return L("powerUIWoodAdd"), entity:GetWood() <= PLUGIN.woodCapacity - 1
	end, true)

	self:AddButton(nil, "cleanAsh", nil, function()
		return L("powerUIAshClean"), entity:GetAsh() > 0 and !entity:GetEnabled()
			and entity:GetTemperature() <= PLUGIN.serviceTemperature
	end, true)
end
