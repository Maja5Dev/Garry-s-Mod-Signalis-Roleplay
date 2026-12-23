
ENT.Type = "anim"
ENT.Base = "ix_food_base"
ENT.PrintName = "Order Terminal"
ENT.Category = "Signalis Food"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "machine"
ENT.powerDemand = 5
ENT.phrase = "foodTerminal"
ENT.modelConfig = "foodTerminalModel"

if (CLIENT) then
	function ENT:GetStatus()
		return L(self:GetNetVar("powered", true) and "powerOn" or "powerOff")
	end
end
