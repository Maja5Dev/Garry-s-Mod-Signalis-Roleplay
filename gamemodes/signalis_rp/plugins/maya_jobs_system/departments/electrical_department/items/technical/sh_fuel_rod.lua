
ITEM.name = "Fuel rod"
-- TODO: give it its own model
ITEM.model = Model("models/eternalis/items/technical/oxy_tank.mdl")
ITEM.description = "A sealed metal rod filled with fuel pellets for the facility's reactor."
ITEM.skin = 0

ITEM.width = 4
ITEM.height = 1

ITEM.weight = 4

-- Rods that were taken out early keep the fuel they had left
function ITEM:GetDescription()
	return self.description .. "\nFuel left: " .. math.ceil(self:GetData("fuel", 100)) .. "%"
end
