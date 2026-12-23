
ITEM.name = "Watering can"
ITEM.model = Model("models/eternalis/items/misc/watering_can.mdl")
ITEM.description = "A watering can, used to water plants."
ITEM.skin = 0

ITEM.width = 2
ITEM.height = 2

ITEM.weight = 0.3

function ITEM:GetDescription()
	return self.description .. "\nWater left: " .. self:GetData("water", 0) .. " / 200"
end

ITEM.functions.Fill = {
	OnRun = function(item)
		ix.plugin.Get("food_department"):FillCan(item.player, item)

		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and ix.plugin.Get("food_department") != nil
	end
}
