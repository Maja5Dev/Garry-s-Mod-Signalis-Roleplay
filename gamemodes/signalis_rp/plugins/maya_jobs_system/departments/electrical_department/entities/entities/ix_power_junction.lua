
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
	function ENT:GetStatus()
		if (self:GetFault() != 0) then
			return L("powerFault" .. self:GetFault())
		elseif (!self:GetEnabled()) then
			return L("powerSwitchedOff")
		end

		return L(self:GetNetVar("powered", false) and "powerOn" or "powerOff")
	end

	function ENT:GetLampState()
		if (self:GetFault() != 0) then
			return "fault"
		end

		return self:GetNetVar("powered", false) and "running" or nil
	end

	-- Broken boxes spark now and then, so they can be found
	function ENT:Think()
		if (self:GetFault() != 0) then
			ix.plugin.Get("electrical_department"):EmitEffect(self, "sparks")
		end
	end
end
