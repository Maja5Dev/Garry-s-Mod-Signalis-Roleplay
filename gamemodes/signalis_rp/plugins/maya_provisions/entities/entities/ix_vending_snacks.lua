
ENT.Type = "anim"
ENT.PrintName = "Snack Machine"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.model = "models/signalis_rp/vending_food.mdl"
ENT.phrase = "vendingSnacks"
ENT.maxStock = 6

-- item ID, price
ENT.items = {
	{"crisps_salted", 15},
	{"crackers", 10},
	{"ration_chocolate", 20},
	{"protein_bar", 20},
	{"sardines", 25},
	{"fortune_cookie", 5}
}

function ENT:GetStock(index)
	return self:GetNetVar("stock", {})[index] or self.maxStock
end

-- the server finds what was picked by this, so it has to be the same on both sides
function ENT:GetOptionName(index)
	local info = self.items[index]
	local itemTable = ix.item.list[info[1]]

	return (itemTable and itemTable.name or info[1]) .. " - " .. ix.currency.Get(info[2])
end

if SERVER then
	function ENT:Initialize()
		self:SetModel(self.model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)

		local physics = self:GetPhysicsObject()

		if IsValid(physics) then
			physics:EnableMotion(false)
			physics:Sleep()
		end
	end

	function ENT:Think()
		if self.restockAt and self.restockAt < CurTime() then
			self.restockAt = nil
			self:SetNetVar("stock", {})
		end

		self:NextThink(CurTime() + 5)

		return true
	end

	function ENT:Sell(client, index)
		local uniqueID, price = self.items[index][1], self.items[index][2]
		local character = client:GetCharacter()

		if !character or (self.nextSale or 0) > CurTime() then return end
		self.nextSale = CurTime() + 1

		local restockTime = ix.config.Get("vendingRestockTime", 30)

		if restockTime > 0 and self:GetStock(index) <= 0 then
			self:EmitSound("buttons/button2.wav", 50)
			client:NotifyLocalized("vendingSoldOut")
			return
		end

		if !character:HasMoney(price) then
			self:EmitSound("buttons/button2.wav", 50)
			client:NotifyLocalized("vendingNeedMoney", ix.currency.Get(price))
			return
		end

		character:TakeMoney(price)

		if !character:GetInventory():Add(uniqueID) then
			-- no space left, so it falls on the floor
			ix.item.Spawn(uniqueID, client)
		end

		if restockTime > 0 then
			local stock = table.Copy(self:GetNetVar("stock", {}))
			stock[index] = self:GetStock(index) - 1

			self:SetNetVar("stock", stock)
			self.restockAt = self.restockAt or CurTime() + restockTime * 60
		end

		self:EmitSound("buttons/button4.wav", 60)
		client:NotifyLocalized("vendingPurchased", ix.currency.Get(price))
	end

	function ENT:OnOptionSelected(client, option)
		for i = 1, #self.items do
			if option == self:GetOptionName(i) then
				self:Sell(client, i)
				return
			end
		end
	end
else
	ENT.PopulateEntityInfo = true

	function ENT:GetEntityMenu(client)
		local options = {}

		for i = 1, #self.items do
			options[self:GetOptionName(i)] = true
		end

		return options
	end

	function ENT:Draw()
		self:DrawModel()
	end

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L(self.phrase))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L("vendingMachineDesc"))
		description:SizeToContents()
	end
end
