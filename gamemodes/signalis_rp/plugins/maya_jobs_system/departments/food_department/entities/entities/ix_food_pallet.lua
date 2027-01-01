
ENT.Type = "anim"
ENT.Base = "ix_food_base"
ENT.PrintName = "Food Pallet"
ENT.Category = "Signalis Food"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.Spawnable = false -- arrives at a delivery point once it was ordered
ENT.phrase = "foodPallet"
ENT.modelConfig = "foodPalletModel"

ENT.Variables = {
	{"Float", "Freshness", 100}
}

-- Supply workers can unpack what they ordered and carry it to the food department
function ENT:CanOperate(client, action)
	local supply = ix.plugin.Get("supply_department")

	return scripted_ents.GetStored("ix_food_base").t.CanOperate(self, client, action) or supply != nil and supply:IsWorker(client)
end

if (SERVER) then
	function ENT:OnInitialized()
		self.crates = {}
		ix.plugin.Get("food_department"):AddEntity(self)
	end

	-- A list of {item ID, amount}
	function ENT:SetCrates(crates)
		self.crates = crates
		self:SetNetVar("crates", crates)
	end

	function ENT:GetSavedValues()
		local values = scripted_ents.GetStored("ix_power_base").t.GetSavedValues(self)
		values.crates = self.crates

		return values
	end

	function ENT:LoadSavedValues(values)
		scripted_ents.GetStored("ix_power_base").t.LoadSavedValues(self, values)

		local crates = {}

		for _, crate in ipairs(values.crates or {}) do
			if (ix.item.list[crate[1]]) then
				crates[#crates + 1] = crate
			end
		end

		self:SetCrates(crates)
	end
else
	local BOX_MODEL = "models/signalis_rp/food_crate.mdl"
	local BOX_GAP = 0.2
	local MAX_HEIGHT = 66
	local DRAW_DISTANCE = 2500 * 2500

	function ENT:Initialize()
		self:SetRenderBounds(self:OBBMins(), self:OBBMaxs() + Vector(0, 0, MAX_HEIGHT))
	end

	function ENT:GetStatus()
		return L("foodStatusCrates", #self:GetNetVar("crates", {}))
	end

	-- One box for every crate that is left, in layers of four
	function ENT:Draw()
		self:DrawModel()

		if (EyePos():DistToSqr(self:GetPos()) > DRAW_DISTANCE) then return end

		if (!IsValid(self.box)) then
			self.box = ClientsideModel(BOX_MODEL, RENDERGROUP_OPAQUE)

			if (!IsValid(self.box)) then return end

			self.box:SetNoDraw(true)

			local mins, maxs = self.box:GetModelBounds()

			self.boxCenter = (mins + maxs) * 0.5
			self.boxBottom = mins.z
			self.boxSize = maxs - mins
		end

		local center, top = self:OBBCenter(), self:OBBMaxs().z

		for i = 0, #self:GetNetVar("crates", {}) - 1 do
			local position = Vector(
				center.x + (i % 2 - 0.5) * (self.boxSize.x + BOX_GAP) - self.boxCenter.x,
				center.y + (math.floor(i / 2) % 2 - 0.5) * (self.boxSize.y + BOX_GAP) - self.boxCenter.y,
				top + math.floor(i / 4) * self.boxSize.z - self.boxBottom)

			self.box:SetPos(self:LocalToWorld(position))
			self.box:SetAngles(self:GetAngles())
			self.box:SetupBones()
			self.box:DrawModel()
		end
	end

	function ENT:OnRemove()
		if (IsValid(self.box)) then
			self.box:Remove()
		end
	end
end
