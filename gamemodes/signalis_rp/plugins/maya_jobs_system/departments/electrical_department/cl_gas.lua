local PLUGIN = PLUGIN

local COLOR_GOOD = Color(80, 150, 80)
local COLOR_BAD = Color(200, 38, 19)

local HOSE_MATERIAL = Material("cable/cable2")
local HOSE_COLOR = Color(150, 40, 30)
local HOSE_WIDTH = 2.5
local HOSE_SEGMENTS = 10
local HOSE_DISTANCE = 2000 * 2000

hook.Add("PostDrawOpaqueRenderables", "ixGasHoses", function(bDepth, bSkybox)
	if (bDepth or bSkybox) then return end

	for _, class in ipairs({"ix_gas_tank", "ix_gas_storage"}) do
		for _, tank in ipairs(ents.FindByClass(class)) do
			local reactor = tank:GetReactor()

			if (!IsValid(reactor) or tank:IsDormant() or reactor:IsDormant()
			or EyePos():DistToSqr(tank:GetPos()) > HOSE_DISTANCE) then
				continue
			end

			local from = PLUGIN:GetAttachmentPos(tank, "leak") or tank:WorldSpaceCenter()
			local to = PLUGIN:GetAttachmentPos(reactor, "inlet") or reactor:WorldSpaceCenter()
			-- it hangs down, but not through the floor
			local floor = math.min(tank:WorldSpaceAABB().z, reactor:WorldSpaceAABB().z) + 1
			local sag = math.min(from:Distance(to) * 0.25, 30)

			render.SetMaterial(HOSE_MATERIAL)
			render.StartBeam(HOSE_SEGMENTS + 1)

			for i = 0, HOSE_SEGMENTS do
				local fraction = i / HOSE_SEGMENTS
				local position = LerpVector(fraction, from, to)
				position.z = math.max(floor, position.z - math.sin(fraction * math.pi) * sag)

				render.AddBeam(position, HOSE_WIDTH, fraction * from:Distance(to) / 16, HOSE_COLOR)
			end

			render.EndBeam()
		end
	end
end)

local function Percent(value)
	return math.Round(value) .. "%", value / 100, value < 30 and COLOR_BAD or COLOR_GOOD
end

local builders = PLUGIN.panelBuilders

function builders.ix_gas_reactor(self, entity)
	local maximum = PLUGIN.meltTemperature
	local optimalMin, optimalMax = PLUGIN.optimalMin, PLUGIN.optimalMax

	self:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)

	self:AddReading("powerUITemperature", function()
		local temperature = entity:GetTemperature()

		return math.Round(temperature) .. " °C", temperature / maximum, temperature >= optimalMin and COLOR_GOOD or nil
	end, optimalMin / maximum, optimalMax / maximum)

	self:AddReading("powerUIOutput", function()
		local output = entity:GetOutput()

		return math.Round(output) .. " kW", output / ix.config.Get("electricalGasReactorOutput")
	end)

	self:AddReading("powerUIDemand", function()
		return math.Round(entity:GetDemand()) .. " kW", entity:GetDemand() / ix.config.Get("electricalGasReactorOutput")
	end)

	self:AddReading("powerUIBuildup", function()
		local buildup = entity:GetBuildup()

		return math.Round(buildup) .. "%", buildup / 100, buildup > PLUGIN.gasAlarmBuildup and COLOR_BAD or nil
	end)

	self:AddReading("powerUICondition", function()
		return Percent(entity:GetCondition())
	end)

	self:AddReading("powerUIChamber", function()
		local time = entity:GetUnstableTime()

		if (time <= 0) then
			return L(entity:GetCondition() > 0 and "powerUICoreStable" or "powerUICoreBroken")
		end

		return L("powerUIChamberUnstable", string.ToMinutesSeconds(time)),
			math.min(1, time / math.max(1, ix.config.Get("electricalMeltdownTime") * 60)), COLOR_BAD
	end)

	self:AddReading("powerUIGasSupply", function()
		local left, capacity = entity:GetGasLeft(), entity:GetGasCapacity()

		if (capacity <= 0) then
			return L("powerUIGasNoTanks"), 0
		end

		local fraction = left / capacity
		local text = math.Round(fraction * 100) .. "%"

		if (entity:GetEnabled() and left > 0) then
			if (entity:GetFuelPaused()) then
				text = L("powerUIRodPaused", text)
			elseif (entity:GetGasFlow() > 0) then
				text = L("powerUIRodTime", text,
					string.NiceTime(left * ix.config.Get("electricalGasBottleTime") * 60 / (entity:GetGasFlow() / 100)))
			end
		end

		return text, fraction, fraction < 0.3 and COLOR_BAD or COLOR_GOOD
	end)

	self:AddSlider("powerUIGasFlow", "powerUIGasFlowHint", "gasFlow", entity:GetGasFlow(), 100)
	self:AddSlider("powerUIAirFlow", "powerUIAirFlowHint", "airFlow", entity:GetAirFlow(), 100)

	self:AddButton(nil, "toggle", nil, function()
		return L(entity:GetEnabled() and "powerUIStop" or "powerUIStart"), true
	end)

	self:AddButton(nil, "repair", nil, function()
		return L("powerUIRepair"), entity:GetCondition() < 100 and !entity:GetEnabled()
			and entity:GetTemperature() <= PLUGIN.serviceTemperature
	end, true)
end

local function BuildTank(self, entity)
	self:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)

	self:AddReading("powerUIGas", function()
		return Percent(entity:GetGas())
	end)

	self:AddReading("powerUICondition", function()
		return Percent(entity:GetCondition())
	end)

	-- Taking the hose off is done at once, so the panel can stay
	local button = self:AddButton(nil, "connect", nil, function()
		return L(entity:GetConnected() and "powerUIHoseOff" or "powerUIHoseOn"), true
	end)

	button.DoClick = function()
		local bConnected = entity:GetConnected()
		self:Send("connect")

		if (!bConnected) then
			self:Remove()
		end
	end

	self:AddButton(nil, "repair", nil, function()
		return L("powerUIRepair"), entity:GetCondition() < 100
	end, true)
end

function builders.ix_gas_tank(self, entity)
	BuildTank(self, entity)

	if (entity:CanPickUp()) then
		self:AddButton(nil, "pickup", nil, function()
			return L("powerUIPickup"), true
		end, true)
	end
end

function builders.ix_gas_storage(self, entity)
	BuildTank(self, entity)

	self:AddButton(nil, "fill", nil, function()
		return L("powerUIGasFill"), entity:GetGas() < 100
	end, true)

	self:AddButton(nil, "drain", nil, function()
		return L("powerUIGasDrain"), entity:GetGas() > 0
	end, true)
end
