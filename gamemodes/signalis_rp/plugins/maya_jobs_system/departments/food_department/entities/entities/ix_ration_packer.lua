
ENT.Type = "anim"
ENT.Base = "ix_food_base"
ENT.PrintName = "Ration Packer"
ENT.Category = "Signalis Food"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "machine"
ENT.powerDemand = 30
ENT.variant = "hydroponics"
ENT.bTakesCrates = true
ENT.phrase = "foodPacker"
ENT.modelConfig = "foodPackerModel"

-- How much food is in it, as the hunger it would take away
ENT.Variables = {
	{"Int", "Ingredients", 0}
}

if (SERVER) then
	function ENT:GetRoomFor(uniqueID)
		local plugin = ix.plugin.Get("food_department")
		local value = plugin:GetFoodValue(uniqueID)

		if (value <= 0) then
			return 0, "foodNotIngredient"
		end

		return math.floor((plugin.packerSize - self:GetIngredients()) / value)
	end

	function ENT:StoreItems(uniqueID, amount)
		self:SetIngredients(self:GetIngredients() + amount * ix.plugin.Get("food_department"):GetFoodValue(uniqueID))
	end
else
	function ENT:GetStatus()
		if (!self:GetNetVar("powered", true)) then
			return L("powerOff")
		end

		return L("foodStatusIngredients", self:GetIngredients(), ix.plugin.Get("food_department").packerSize)
	end
end
