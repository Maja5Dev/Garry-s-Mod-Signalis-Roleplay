
ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Wood Generator"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "reactor" -- the grid only cares about how much power it makes
ENT.bWoodGenerator = true
ENT.phrase = "powerWoodGenerator"
ENT.modelConfig = "electricalWoodGeneratorModel"

ENT.Variables = {
	{"Bool", "Enabled", false},
	{"Float", "Wood", 0}, -- pieces left, the one that's burning counts as a part of one
	{"Float", "Draught", 100}, -- percent
	{"Float", "Ash", 0}, -- percent, the fire goes out at 100
	{"Float", "Temperature", 20},
	{"Float", "Output", 0},
	{"Float", "Demand", 0},
	{"Bool", "Overvoltage", false},
	{"Bool", "FuelPaused", false}
}

if (CLIENT) then
	local BURN_SOUND = "eternalis/environment/ambience/loops/furnace_fire.wav"

	function ENT:GetStatus()
		local output = math.Round(self:GetOutput())

		if (self:GetAsh() >= 100) then
			return L("powerWoodClogged")
		elseif (self:GetOvervoltage()) then
			return L("powerOvervoltage")
		elseif (self:GetEnabled()) then
			return L("powerRunning", output)
		end

		-- the boiler still has steam for a while after the fire went out
		return output > 0 and L("powerWoodCooling", output) or L("powerOffline")
	end

	function ENT:GetLampState()
		if (self:GetAsh() >= 100) then
			return "fault"
		elseif (!self:GetEnabled()) then
			return
		end

		return (self:GetOvervoltage() or self:GetAsh() > ix.plugin.Get("electrical_department").woodAshLimit)
			and "warning" or "running"
	end

	function ENT:Think()
		local plugin = ix.plugin.Get("electrical_department")
		local wood = self:GetWood()

		self:UpdateLoop(self:GetEnabled() and BURN_SOUND or nil, 65, 0.6)

		-- the flames behind the door, and the pile next to it
		self:SetSkin(self:GetEnabled() and 1 or 0)

		local pile = self:FindBodygroupByName("wood")

		if (pile >= 0) then
			self:SetBodygroup(pile, wood <= 0 and 0 or wood <= plugin.woodCapacity * 0.5 and 1 or 2)
		end

		if (self:GetEnabled()) then
			plugin:EmitEffect(self, "exhaust", "stack1")
		end
	end
end
