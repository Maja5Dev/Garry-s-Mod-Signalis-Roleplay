
ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Reactor"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "reactor"
ENT.phrase = "powerReactor"
ENT.modelConfig = "electricalReactorModel"

ENT.Variables = {
	{"Bool", "Enabled", false},
	{"Float", "ControlRods", 100}, -- percent pushed in, 100 stops the reaction
	{"Float", "Coolant", 50},
	{"Float", "Temperature", 20},
	{"Float", "Output", 0},
	{"Float", "Condition", 100},
	{"Float", "Demand", 0}, -- what the facility needs right now
	{"Bool", "Overvoltage", false}, -- more power than anyone uses, which breaks things faster
	{"Float", "Fuel1", -1}, -- percent left, or -1 when there is no rod in the slot
	{"Float", "Fuel2", -1},
	{"Float", "Fuel3", -1},
	{"Float", "Fuel4", -1}
}

function ENT:GetFuel(slot)
	return self["GetFuel" .. slot](self)
end

function ENT:SetFuel(slot, fuel)
	self["SetFuel" .. slot](self, fuel)
end

if (SERVER) then
	local HUM_SOUND = "ambient/machines/transformer_loop.wav"

	function ENT:Think()
		if (self:GetEnabled() != (self.hum != nil)) then
			if (self.hum) then
				self.hum:Stop()
				self.hum = nil
			else
				self.hum = CreateSound(self, HUM_SOUND)
				self.hum:SetSoundLevel(75)
				self.hum:Play()
			end
		end

		self:NextThink(CurTime() + 0.5)

		return true
	end

	function ENT:OnRemove()
		if (self.hum) then
			self.hum:Stop()
		end
	end
else
	function ENT:GetStatus()
		if (self:GetOvervoltage()) then
			return L("powerOvervoltage")
		end

		return self:GetEnabled() and L("powerRunning", math.Round(self:GetOutput())) or L("powerOffline")
	end
end
