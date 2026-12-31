
ENT.Type = "anim"
ENT.Base = "ix_food_base"
ENT.PrintName = "Hydroponic Tray"
ENT.Category = "Signalis Food"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "machine"
ENT.powerDemand = 10
ENT.variant = "hydroponics"
ENT.phrase = "foodTray"
ENT.modelConfig = "foodTrayModel"

-- Crop is the item ID of the seeds, Problem is a number of PLUGIN.problems
ENT.Variables = {
	{"String", "Crop", ""},
	{"Float", "Growth", 0},
	{"Float", "Water", 0},
	{"Float", "Nutrients", 0},
	{"Float", "Condition", 100},
	{"Int", "Problem", 0}
}

if (SERVER) then
	-- What is left of the water and nutrients stays in the tray
	function ENT:ClearPlant()
		self:SetCrop("")
		self:SetGrowth(0)
		self:SetCondition(100)
		self:SetProblem(0)
	end
else
	local PLANT_MODEL = "models/eternalis/items/misc/lilium_plant.mdl"
	local PLANT_COUNT = 4
	local PLANT_HEIGHT = 26
	local PRODUCE_SIZE = 7
	local PRODUCE_OFFSET = Vector(4, 0, 0)
	local SOIL_HEIGHT = 0.6 -- where plants stand, as a share of the height of the tray
	local DRAW_DISTANCE = 2000 * 2000

	function ENT:Initialize()
		self:SetRenderBounds(self:OBBMins(), self:OBBMaxs() + Vector(0, 0, PLANT_HEIGHT))
	end

	function ENT:GetStatus()
		local plugin = ix.plugin.Get("food_department")
		local crop = plugin.crops[self:GetCrop()]
		local problem = plugin.problems[self:GetProblem()]

		if (!crop) then
			return L("foodStatusEmpty")
		elseif (self:GetCondition() <= 0) then
			return L("foodStatusDead")
		elseif (problem) then
			return L("foodProblem_" .. problem)
		elseif (self:GetWater() <= 0) then
			return L("foodStatusDry")
		elseif (self:GetGrowth() >= 100) then
			return L("foodStatusRipe", plugin:GetItemName(crop.item))
		elseif (!self:GetNetVar("powered", true)) then
			return L("powerOff")
		elseif (plugin:GetTemperature() < plugin.plantCold) then
			return L("foodStatusCold")
		end

		return L("foodStatusGrowing", plugin:GetItemName(crop.item), math.floor(self:GetGrowth()))
	end

	-- Where plants stand: in the holes of the model, or in a row if it doesn't have any
	function ENT:GetPlantSpots()
		if (self.plantSpots and self.plantModel == self:GetModel()) then
			return self.plantSpots
		end

		local spots = {}
		local mins, maxs = self:OBBMins(), self:OBBMaxs()
		local size = maxs - mins

		while (true) do
			local position = ix.plugin.Get("electrical_department"):GetAttachmentPos(self, "plant" .. #spots + 1)

			if (!position) then break end

			spots[#spots + 1] = self:WorldToLocal(position)
		end

		if (#spots == 0) then
			local bAlongX = size.x > size.y

			for i = 1, PLANT_COUNT do
				local along = (i - 0.5) / PLANT_COUNT * 0.8 + 0.1

				spots[i] = Vector(
					mins.x + size.x * (bAlongX and along or 0.5),
					mins.y + size.y * (bAlongX and 0.5 or along),
					mins.z + size.z * SOIL_HEIGHT)
			end
		end

		self.plantSpots = spots
		self.plantModel = self:GetModel()

		return spots
	end

	local function CreateModel(model)
		local entity = ClientsideModel(model, RENDERGROUP_OPAQUE)

		if (IsValid(entity)) then
			entity:SetNoDraw(true)
		end

		return entity
	end

	-- Draws a model with its bottom at a position, scaled so that its longest side has a size
	local function DrawAt(entity, position, angles, size)
		local mins, maxs = entity:GetModelBounds()
		local scale = size / math.max(maxs.x - mins.x, maxs.y - mins.y, maxs.z - mins.z, 1)

		entity:SetModelScale(scale)
		entity:SetPos(position - Vector(0, 0, mins.z * scale))
		entity:SetAngles(angles)
		entity:SetupBones()
		entity:DrawModel()
	end

	function ENT:Draw()
		self:DrawModel()

		local crop = ix.plugin.Get("food_department").crops[self:GetCrop()]

		if (!crop or EyePos():DistToSqr(self:GetPos()) > DRAW_DISTANCE) then return end

		if (!IsValid(self.plant)) then
			self.plant = CreateModel(PLANT_MODEL)
			if (!IsValid(self.plant)) then return end
		end

		local bRipe = self:GetGrowth() >= 100 and self:GetCondition() > 0

		if (bRipe) then
			local model = ix.item.list[crop.item].model

			if (!IsValid(self.produce)) then
				self.produce = CreateModel(model)
			elseif (self.produceModel != model) then
				self.produce:SetModel(model)
			end

			self.produceModel = model
		end

		local health = self:GetCondition() / 100

		for i, position in ipairs(self:GetPlantSpots()) do
			local angles = Angle(0, i * 100, 0)

			-- Plants that are doing badly turn brown
			render.SetColorModulation(0.45 + 0.55 * health, 0.3 + 0.7 * health, 0.2 + 0.8 * health)
			DrawAt(self.plant, self:LocalToWorld(position), angles, PLANT_HEIGHT * (0.2 + 0.8 * self:GetGrowth() / 100))
			render.SetColorModulation(1, 1, 1)

			if (bRipe and IsValid(self.produce)) then
				DrawAt(self.produce, self:LocalToWorld(position + PRODUCE_OFFSET), angles, PRODUCE_SIZE)
			end
		end
	end

	function ENT:OnRemove()
		if (IsValid(self.plant)) then
			self.plant:Remove()
		end

		if (IsValid(self.produce)) then
			self.produce:Remove()
		end
	end
end
