
ENT.Type = "anim"
ENT.Base = "ix_power_reactor" -- also makes it explode when it's shot, sets off the alarms and so on
ENT.PrintName = "Gas Reactor"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.bGasReactor = true
ENT.phrase = "powerGasReactor"
ENT.modelConfig = "electricalGasReactorModel"

ENT.Variables = {
	{"Bool", "Enabled", false},
	{"Float", "GasFlow", 50}, -- percent opened
	{"Float", "AirFlow", 50},
	{"Float", "Temperature", 20},
	{"Float", "Output", 0},
	{"Float", "Condition", 100},
	{"Float", "Demand", 0},
	{"Bool", "Overvoltage", false},
	{"Float", "Buildup", 0}, -- percent of unburnt gas, it goes off at 100
	{"Float", "GasLeft", 0}, -- in all connected tanks, in bottles
	{"Float", "GasCapacity", 0},
	{"Bool", "FuelPaused", false},
	{"Float", "UnstableTime", 0}
}

-- There are no fuel rods in this one, so nothing is radioactive when it explodes
function ENT:GetFuel(slot)
	return -1
end

function ENT:SetFuel(slot, fuel)
end

if (CLIENT) then
	local BURN_SOUND = "eternalis/environment/ambience/loops/furnace_fire.wav"

	function ENT:HasBuildup()
		return self:GetBuildup() > ix.plugin.Get("electrical_department").gasAlarmBuildup
	end

	function ENT:GetLampState()
		if (self:HasBuildup() or self:GetCondition() <= 0) then
			return "fault"
		elseif (!self:GetEnabled()) then
			return
		end

		return self:GetOvervoltage() and "warning" or "running"
	end

	function ENT:Think()
		local plugin = ix.plugin.Get("electrical_department")

		self:UpdateLoop(self:GetEnabled() and BURN_SOUND or nil, 65, 0.6)

		-- the flames behind the window
		self:SetSkin(self:GetEnabled() and self:GetOutput() + self:GetTemperature() > 40 and 1 or 0)

		if (self:HasBuildup()) then
			plugin:EmitEffect(self, "gas")
		elseif (self:GetCondition() <= 0) then
			plugin:EmitEffect(self, "smoke")
		elseif (self:GetEnabled()) then
			plugin:EmitEffect(self, "exhaust", "stack" .. math.random(1, 2))
		end
	end
end
