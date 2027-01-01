
-- Shared by everything that keeps a stock of food. Crates are put away by bumping them into it.

ENT.Type = "anim"
ENT.Base = "ix_food_base"
ENT.PrintName = "Food Storage"
ENT.Category = "Signalis Food"
ENT.Spawnable = false
ENT.AdminOnly = true

ENT.bTakesCrates = true

ENT.Variables = {
	{"Int", "Rotten", 0}
}

-- Entities set these: storageKind (see PLUGIN:GetSpoilRate) and sizeConfig.

function ENT:GetCapacity()
	return ix.config.Get(self.sizeConfig)
end

if (SERVER) then
	-- Entities are initialized before their saved values are loaded
	function ENT:OnInitialized()
		self.stock = {}
		self:SyncStock()

		ix.plugin.Get("food_department"):AddEntity(self)
	end

	-- Clients get the amounts and a rounded freshness, and only when those changed
	function ENT:SyncStock()
		local shown, parts = {}, {}

		for uniqueID, info in SortedPairs(self.stock) do
			shown[uniqueID] = {info[1], math.ceil(info[2] / 5) * 5}
			parts[#parts + 1] = uniqueID .. " " .. info[1] .. " " .. shown[uniqueID][2]
		end

		local text = table.concat(parts, ",")

		if (self.sentStock != text) then
			self.sentStock = text
			self:SetNetVar("stock", shown)
		end
	end

	-- Rotten food takes up space until someone throws it out
	function ENT:GetRoomFor(uniqueID)
		local count = ix.plugin.Get("food_department"):GetStockCount(self.stock)

		return math.max(0, self:GetCapacity() - count - self:GetRotten())
	end

	function ENT:StoreItems(uniqueID, amount, freshness)
		ix.plugin.Get("food_department"):AddToStock(self.stock, uniqueID, amount, freshness)
		self:SyncStock()
	end

	-- self.BaseClass would call itself forever from entities based on this one, and baseclass.Get can be empty
	function ENT:GetSavedValues()
		local values = scripted_ents.GetStored("ix_power_base").t.GetSavedValues(self)
		values.stock = self.stock

		return values
	end

	function ENT:LoadSavedValues(values)
		scripted_ents.GetStored("ix_power_base").t.LoadSavedValues(self, values)

		-- Items may have been removed from the schema since
		for uniqueID, info in pairs(values.stock or {}) do
			if (ix.item.list[uniqueID]) then
				self.stock[uniqueID] = {info[1], info[2]}
			end
		end

		self:SyncStock()
	end
else
	function ENT:GetStatus()
		local count = 0

		for _, info in pairs(self:GetNetVar("stock", {})) do
			count = count + info[1]
		end

		if (self.powerDemand and !self:GetNetVar("powered", true)) then
			return L("powerOff")
		elseif (self:GetRotten() > 0) then
			return L("foodStatusRotten")
		end

		return L("foodStatusStock", count, self:GetCapacity())
	end
end
