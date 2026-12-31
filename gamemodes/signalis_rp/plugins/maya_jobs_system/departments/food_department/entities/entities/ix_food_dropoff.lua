
ENT.Type = "anim"
ENT.Base = "ix_food_base"
ENT.PrintName = "Delivery Point"
ENT.Category = "Signalis Food"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.phrase = "foodDropoff"
ENT.modelConfig = "foodDropoffModel"

if (SERVER) then
	-- Lies flat on the floor, there is nothing to open
	function ENT:OnInitialized()
		-- Models without markings of their own get some
		if (self:SkinCount() < 2) then
			self:SetMaterial("phoenix_storms/stripes")
		end
	end

	function ENT:Use()
	end
else
	function ENT:GetStatus()
		local orders = GetNetVar("foodOrders", {}).orders or {}

		return L("foodStatusOrders", #orders)
	end
end
