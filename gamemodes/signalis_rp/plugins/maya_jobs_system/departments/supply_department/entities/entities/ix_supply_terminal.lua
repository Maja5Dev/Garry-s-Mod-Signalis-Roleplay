
ENT.Type = "anim"
ENT.Base = "ix_supply_base"
ENT.PrintName = "Supply Terminal"
ENT.Category = "Signalis Supply"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "machine"
ENT.powerDemand = 5
ENT.phrase = "supplyTerminal"
ENT.modelConfig = "supplyTerminalModel"

if (CLIENT) then
	function ENT:GetStatus()
		if (!self:GetNetVar("powered", true)) then
			return L("powerOff")
		end

		return L("supplyStatusRequests", #(GetNetVar("supplyInfo", {}).requests or {}))
	end
end
