
ITEM.name = "Spent fuel rod"
ITEM.model = Model("models/signalis_rp/fuel_rod.mdl")
ITEM.description = "A used up reactor fuel rod. It's still warm."
ITEM.skin = 0

ITEM.width = 4
ITEM.height = 1

ITEM.weight = 4

-- the model stands upright, the icon shows it lying down
ITEM.iconCam = {
	pos = Vector(200, 0, 0),
	ang = Angle(0, 180, 90),
	fov = 22
}
