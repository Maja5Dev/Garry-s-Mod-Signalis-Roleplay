
ENT.Type = "anim"
ENT.Base = "ix_supply_base"
ENT.PrintName = "Supply Delivery Point"
ENT.Category = "Signalis Supply"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.phrase = "supplyDropoff"
ENT.modelConfig = "supplyDropoffModel"

if (SERVER) then
	-- Lies flat on the floor, there is nothing to open
	function ENT:OnInitialized()
		self:SetMaterial("phoenix_storms/stripes")
	end

	function ENT:Use()
	end
else
	function ENT:GetStatus()
		return L("supplyStatusOrders", #(GetNetVar("supplyInfo", {}).orders or {}))
	end
end
