
ITEM.name = "Tray"
ITEM.model = Model("models/eternalis/items/rations/tray.mdl")
ITEM.width = 2
ITEM.height = 1
ITEM.description = "A plastic tray with compartments for different types of food."

ITEM.weight = 0.3

ITEM.AcceptableBases = {
    ["base_food"] = true,
    ["base_drinkable"] = true
}

-- Part of the tray's length and width that is left free along each edge, so food doesn't stand on the rim.
ITEM.foodInset = 0.08

-- Called when the tray appears in the world. What is on it is kept in the item data, because clients don't get the
-- inventory of a dropped tray and the server doesn't load it again after a restart until someone picks the tray up.
function ITEM:OnEntityCreated(entity)
	local inventory = self:GetInventory()

	if (!inventory) then return end

	local food = {}

	for _, item in pairs(inventory:GetItems()) do
		food[#food + 1] = {item.uniqueID, item.gridX, item.gridY, item:IsRotated()}
	end

	if (#food > 0) then
		self:SetData("food", food)
	elseif (self:GetData("food")) then
		self:SetData("food", nil)
	end
end

if (CLIENT) then
	-- height samples taken along each side of an inventory slot
	local SAMPLES = 4

	local surfaces = {}
	local foodModels = {}

	-- One hidden model for each model path, it is moved around to draw every piece of food that uses it.
	local function GetFoodModel(path)
		if (!IsValid(foodModels[path])) then
			local model = ClientsideModel(path, RENDERGROUP_OTHER)

			if (!IsValid(model)) then return end

			model:SetNoDraw(true)
			foodModels[path] = model
		end

		return foodModels[path]
	end

	-- Measures the tray model once: its bounds, which way the inventory grid lies on it and how high its surface is.
	local function GetSurface(entity, item)
		local path = entity:GetModel()

		if (surfaces[path]) then
			return surfaces[path]
		end

		local vertices = {}

		for _, part in ipairs(util.GetModelMeshes(path) or {}) do
			for _, vertex in ipairs(part.triangles) do
				vertices[#vertices + 1] = vertex.pos
			end
		end

		local mins, maxs = entity:GetModelBounds()

		if (#vertices > 0) then
			mins, maxs = Vector(vertices[1]), Vector(vertices[1])

			for _, position in ipairs(vertices) do
				mins.x, maxs.x = math.min(mins.x, position.x), math.max(maxs.x, position.x)
				mins.y, maxs.y = math.min(mins.y, position.y), math.max(maxs.y, position.y)
				mins.z, maxs.z = math.min(mins.z, position.z), math.max(maxs.z, position.z)
			end
		end

		local size = maxs - mins
		local center = (mins + maxs) * 0.5
		local bAlongX = size.x >= size.y
		local usable = 1 - item.foodInset * 2
		local length = (bAlongX and size.x or size.y) * usable
		local width = (bAlongX and size.y or size.x) * usable

		local surface = {
			bAlongX = bAlongX,
			slotLength = length / item.invWidth,
			slotWidth = width / item.invHeight,
			bottom = mins.z,
			heights = {}
		}

		-- Turns a position on the inventory grid, in slots from its top left corner, into one on the model.
		function surface:ToLocal(x, y)
			local along = x * self.slotLength - length * 0.5
			local across = y * self.slotWidth - width * 0.5

			if (self.bAlongX) then
				return center.x + along, center.y - across
			end

			return center.x + across, center.y + along
		end

		local columns, rows = item.invWidth * SAMPLES, item.invHeight * SAMPLES
		local points = {}

		for column = 1, columns do
			for row = 1, rows do
				local x, y = surface:ToLocal((column - 0.5) / SAMPLES, (row - 0.5) / SAMPLES)

				points[#points + 1] = {x = x, y = y, index = (row - 1) * columns + column}
			end
		end

		-- the highest triangle over a point is the surface there
		for i = 1, #vertices - 2, 3 do
			local a, b, c = vertices[i], vertices[i + 1], vertices[i + 2]
			local area = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)

			if (math.abs(area) > 0.0001) then
				local minX, maxX = math.min(a.x, b.x, c.x), math.max(a.x, b.x, c.x)
				local minY, maxY = math.min(a.y, b.y, c.y), math.max(a.y, b.y, c.y)

				for _, point in ipairs(points) do
					if (point.x >= minX and point.x <= maxX and point.y >= minY and point.y <= maxY) then
						local u = ((b.y - c.y) * (point.x - c.x) + (c.x - b.x) * (point.y - c.y)) / area
						local v = ((c.y - a.y) * (point.x - c.x) + (a.x - c.x) * (point.y - c.y)) / area
						local w = 1 - u - v

						if (math.min(u, v, w) >= -0.0001) then
							local height = u * a.z + v * b.z + w * c.z

							surface.heights[point.index] = math.max(surface.heights[point.index] or height, height)
						end
					end
				end
			end
		end

		-- The middle height under the given slots, so the ridges between compartments don't lift the food up.
		function surface:GetHeight(x, y, slotsX, slotsY)
			local heights = {}

			for column = (x - 1) * SAMPLES + 1, (x - 1 + slotsX) * SAMPLES do
				for row = (y - 1) * SAMPLES + 1, (y - 1 + slotsY) * SAMPLES do
					heights[#heights + 1] = self.heights[(row - 1) * columns + column]
				end
			end

			table.sort(heights)

			return heights[math.ceil(#heights / 2)] or self.bottom
		end

		surfaces[path] = surface

		return surface
	end

	-- Works out where each piece of food goes, in the same place it has in the tray's inventory.
	local function CreateLayout(entity, item, food)
		local surface = GetSurface(entity, item)
		local layout = {}

		for _, info in ipairs(food) do
			local foodItem = ix.item.list[info[1]]
			local model = foodItem and GetFoodModel(foodItem:GetModel())

			if (model) then
				local x, y = info[2], info[3]
				local slotsX, slotsY = foodItem:GetSize(info[4] == true)
				local mins, maxs = model:GetModelBounds()
				local size = maxs - mins
				local sizeX, sizeY = math.max(size.x, 0.1), math.max(size.y, 0.1)

				local spaceX = slotsX * surface.slotLength
				local spaceY = slotsY * surface.slotWidth

				if (!surface.bAlongX) then
					spaceX, spaceY = spaceY, spaceX
				end

				-- turn the food whichever way it fits best and shrink it if it is still too big for its slots
				local straight = math.min(spaceX / sizeX, spaceY / sizeY)
				local turned = math.min(spaceX / sizeY, spaceY / sizeX)
				local scale = math.min(foodItem.scale or 1, math.max(straight, turned))
				local angles = Angle(0, turned > straight and 90 or 0, 0)

				local offset = (mins + maxs) * 0.5 * scale
				offset.z = mins.z * scale
				offset:Rotate(angles)

				local localX, localY = surface:ToLocal(x - 1 + slotsX * 0.5, y - 1 + slotsY * 0.5)
				local height = surface:GetHeight(x, y, slotsX, slotsY)

				layout[#layout + 1] = {
					item = foodItem,
					position = Vector(localX, localY, height) - offset,
					angles = angles,
					scale = scale
				}
			end
		end

		return layout
	end

	-- Called every frame for a tray in the world.
	function ITEM:DrawEntity(entity)
		local food = entity:GetData("food")

		if (!food) then return end

		if (entity.ixTrayFood != food) then
			entity.ixTrayFood = food
			entity.ixTrayLayout = CreateLayout(entity, self, food)
		end

		for _, info in ipairs(entity.ixTrayLayout) do
			local model = GetFoodModel(info.item:GetModel())

			if (model) then
				local position, angles = LocalToWorld(info.position, info.angles, entity:GetPos(), entity:GetAngles())

				model:SetPos(position)
				model:SetAngles(angles)
				model:SetModelScale(info.scale)
				model:SetSkin(info.item:GetSkin())
				model:SetBodyGroups(info.item:GetBodygroups() or "0000000000")
				model:SetupBones()
				model:DrawModel()
			end
		end
	end
end
