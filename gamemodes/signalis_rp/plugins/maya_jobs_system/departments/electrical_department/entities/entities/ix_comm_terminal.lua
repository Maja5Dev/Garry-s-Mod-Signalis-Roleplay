
ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Communication Terminal"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "terminal"
ENT.powerDemand = 5
ENT.phrase = "commTerminal"
ENT.modelConfig = "electricalTerminalModel"

ENT.Variables = {
	{"String", "Department", "electrical_department"}
}

if (SERVER) then
	function ENT:Use(activator)
		if (activator:IsPlayer()) then
			ix.plugin.Get("electrical_department"):OpenTerminal(activator, self)
		end
	end
else
	-- Terminals that aren't wired up have a battery of their own
	function ENT:GetStatus()
		if (!self:GetNetVar("powered", true)) then
			return L("powerOff")
		end

		local department = SH_DEPARTMENTS[self:GetDepartment()]

		return department and department.name or L("powerOn")
	end
end
