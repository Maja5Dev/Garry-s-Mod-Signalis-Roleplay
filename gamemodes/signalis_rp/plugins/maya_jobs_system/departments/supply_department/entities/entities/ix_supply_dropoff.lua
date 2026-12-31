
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
		-- The second skin is the one for Supply. Models without markings of their own get some.
		if (self:SkinCount() > 1) then
			self:SetSkin(1)
		else
			self:SetMaterial("phoenix_storms/stripes")
		end
	end

	function ENT:Use()
	end
else
	function ENT:GetStatus()
		return L("supplyStatusOrders", #(GetNetVar("supplyInfo", {}).orders or {}))
	end
end
