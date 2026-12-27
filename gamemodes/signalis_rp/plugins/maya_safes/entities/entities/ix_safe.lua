
ENT.Type = "anim"
ENT.PrintName = "Safe"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.DisableDuplicator = true -- a copy would have no inventory of its own
ENT.bNoPersist = true -- the safes plugin saves its safes itself

function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "HasCombination")
end

if (SERVER) then
	-- Sits flat against a wall, or stands on the floor facing whoever placed it.
	function ENT:SpawnFunction(client, trace, class)
		if (!trace.Hit) then return end

		local entity = ents.Create(class)
		local bFloor = math.abs(trace.HitNormal.z) > 0.7

		entity:SetAngles(bFloor and Angle(0, client:EyeAngles().y + 180, 0) or trace.HitNormal:Angle())
		entity:SetPos(trace.HitPos)
		entity:Spawn()

		local offset = bFloor and -entity:OBBMins().z or -entity:OBBMins().x
		entity:SetPos(trace.HitPos + trace.HitNormal * offset)

		ix.plugin.Get("maya_safes"):CreateInventory(entity)

		return entity
	end

	function ENT:Initialize()
		local plugin = ix.plugin.Get("maya_safes")

		self:SetModel(self.savedModel or ix.config.Get("safeModel"))
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)
		self:SetHasCombination(self.combination != nil)

		if (self:GetModel() == plugin.defaultModel) then
			self:SetMaterial(plugin.defaultMaterial)
		end

		self.attempts = {}
		self.changers = {}

		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:EnableMotion(false)
		end
	end

	function ENT:GetInventory()
		return ix.item.inventories[self.inventoryID]
	end

	-- The storage window lets players put money in anything that has these two.
	function ENT:GetMoney()
		return self.money or 0
	end

	function ENT:SetMoney(amount)
		self.money = math.max(0, tonumber(amount) or 0)
		ix.plugin.Get("maya_safes"):SaveSafes()
	end

	function ENT:Use(activator)
		if (!activator:IsPlayer() or !activator:GetCharacter() or (activator.ixNextOpen or 0) > CurTime()) then return end

		activator.ixNextOpen = CurTime() + 1
		ix.plugin.Get("maya_safes"):OpenLock(activator, self)
	end

	function ENT:OnRemove()
		if (ix.shuttingDown or self.ixIsSafe or !ix.entityDataLoaded or !self.inventoryID) then return end

		ix.item.inventories[self.inventoryID] = nil

		local query = mysql:Delete("ix_items")
			query:Where("inventory_id", self.inventoryID)
		query:Execute()

		query = mysql:Delete("ix_inventories")
			query:Where("inventory_id", self.inventoryID)
		query:Execute()

		self.bRemoving = true
		ix.plugin.Get("maya_safes"):SaveSafes()
	end
else
	ENT.PopulateEntityInfo = true

	local DRAW_DISTANCE = 1024 * 1024
	local SCALE = 0.05

	function ENT:Draw()
		self:DrawModel()

		local plugin = ix.plugin.Get("maya_safes")

		if (self:GetModel() != plugin.defaultModel or EyePos():DistToSqr(self:GetPos()) > DRAW_DISTANCE) then return end

		local mins, maxs, center = self:OBBMins(), self:OBBMaxs(), self:OBBCenter()

		-- The door can't be seen from the sides or from behind
		if ((EyePos() - self:GetPos()):Dot(self:GetForward()) < maxs.x) then return end

		local angles = self:GetAngles()
		angles:RotateAroundAxis(angles:Up(), 90)
		angles:RotateAroundAxis(angles:Forward(), 90)

		cam.Start3D2D(self:LocalToWorld(Vector(maxs.x + 0.1, center.y, center.z)), angles, SCALE)
			plugin:DrawFront((maxs.y - mins.y) / SCALE, (maxs.z - mins.z) / SCALE, self:GetHasCombination())
		cam.End3D2D()
	end

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L("safe"))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L("safeDesc"))
		description:SizeToContents()

		local status = tooltip:AddRow("status")
		status:SetText(L(self:GetHasCombination() and "safeStatusLocked" or "safeStatusUnset"))
		status:SizeToContents()
	end
end
