
ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Junction Box"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "junction"
ENT.powerDemand = 1
ENT.phrase = "powerJunction"
ENT.modelConfig = "electricalJunctionModel"

ENT.Variables = {
	{"Bool", "Enabled", true},
	{"Int", "Fault", 0},
	{"Int", "Priority", 2},
	{"Int", "LightRadius", 0}, -- map lights this close go out with the box
	{"Float", "Load", 0}
}

if (CLIENT) then
	local SPARK_DELAY = 4

	function ENT:GetStatus()
		if (self:GetFault() != 0) then
			return L("powerFault" .. self:GetFault())
		elseif (!self:GetEnabled()) then
			return L("powerSwitchedOff")
		end

		return L(self:GetNetVar("powered", false) and "powerOn" or "powerOff")
	end

	-- Broken boxes spark now and then, so they can be found
	function ENT:Think()
		if (self:GetFault() == 0 or (self.nextSpark or 0) > CurTime()) then return end

		self.nextSpark = CurTime() + math.Rand(SPARK_DELAY * 0.5, SPARK_DELAY * 1.5)

		local effect = EffectData()
		effect:SetOrigin(self:WorldSpaceCenter())
		effect:SetMagnitude(1)
		effect:SetScale(1)
		effect:SetRadius(2)
		util.Effect("Sparks", effect)
	end
end
