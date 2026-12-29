
ITEM.name = "Fuel rod"
ITEM.model = Model("models/signalis_rp/fuel_rod.mdl")
ITEM.description = "A sealed metal rod filled with fuel pellets for the facility's reactor."
ITEM.skin = 0

ITEM.width = 4
ITEM.height = 1

ITEM.weight = 4

-- Rods that were taken out early keep the fuel they had left
function ITEM:GetDescription()
	return self.description .. "\nFuel left: " .. math.ceil(self:GetData("fuel", 100)) .. "%"
end

-- the model stands upright, the icon shows it lying down
ITEM.iconCam = {
	pos = Vector(200, 0, 0),
	ang = Angle(0, 180, 90),
	fov = 22
}
