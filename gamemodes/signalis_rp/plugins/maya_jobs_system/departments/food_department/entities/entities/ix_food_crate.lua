
ENT.Type = "anim"
ENT.Base = "ix_food_base"
ENT.PrintName = "Food Crate"
ENT.Category = "Signalis Food"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.Spawnable = false -- comes out of pallets, storage and trays
ENT.bMovable = true
ENT.phrase = "foodCrate"
ENT.modelConfig = "foodCrateModel"

ENT.Variables = {
	{"String", "Item", ""},
	{"Int", "Amount", 0},
	{"Float", "Freshness", 100}
}

if (SERVER) then
	local MASS = 25
	local THROW_OUT_TIME = 4

	function ENT:OnInitialized()
		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:SetMass(MASS)
			physics:EnableMotion(true)
			physics:Wake()
		end

		ix.plugin.Get("food_department"):AddEntity(self)
	end

	-- Crates are carried with the hands, using one only does something once it has gone bad
	function ENT:Use(activator)
		if (!activator:IsPlayer() or !activator:GetCharacter() or self:GetFreshness() > 0) then return end

		ix.plugin.Get("electrical_department").DoTimed(activator, self, "foodActionClean", THROW_OUT_TIME, function()
			return self:GetFreshness() <= 0
		end, function()
			self:Remove()
		end, true)
	end

	-- Nothing can be removed or changed in the middle of a collision, so that waits a moment
	function ENT:PhysicsCollide(data)
		local entity = data.HitEntity

		if (!IsValid(entity) or !entity.bTakesCrates or (self.nextStore or 0) > CurTime()) then return end

		self.nextStore = CurTime() + 1

		timer.Simple(0, function()
			if (IsValid(self) and IsValid(entity)) then
				ix.plugin.Get("food_department"):StoreCrate(entity, self, self.ixHeldOwner)
			end
		end)
	end
else
	function ENT:OnPopulateEntityInfo(tooltip)
		local plugin = ix.plugin.Get("food_department")
		local kind = plugin:GetItemKind(self:GetItem())

		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L("foodCrateName", plugin:GetItemName(self:GetItem()), self:GetAmount()))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L("foodKind_" .. kind))
		description:SizeToContents()

		if (kind != "dry") then
			local status = tooltip:AddRow("status")
			status:SetText(self:GetFreshness() > 0 and L("foodFreshness", math.ceil(self:GetFreshness()))
				or L("foodSpoiledUse"))
			status:SizeToContents()
		end
	end
end
