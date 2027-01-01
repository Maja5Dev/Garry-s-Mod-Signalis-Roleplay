local PLUGIN = PLUGIN

ENT.Type = "anim"
ENT.PrintName = "Noticeboard"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.DisableDuplicator = true -- a copy would have no inventory of its own
ENT.bNoPersist = true -- the noticeboard plugin saves these itself

function ENT:SetupDataTables()
	self:NetworkVar("Int", 0, "Notices")
end

if (SERVER) then
	-- Hangs flat on a wall, or stands on the floor facing whoever placed it
	function ENT:SpawnFunction(client, trace, class)
		if (!trace.Hit) then return end

		local entity = ents.Create(class)
		local bFloor = math.abs(trace.HitNormal.z) > 0.7

		entity:SetAngles(bFloor and Angle(0, client:EyeAngles().y + 180, 0) or trace.HitNormal:Angle())
		entity:SetPos(trace.HitPos)
		entity:Spawn()

		-- the back of the model is at its origin
		if (bFloor) then
			entity:SetPos(trace.HitPos + trace.HitNormal * -entity:OBBMins().z)
		end

		PLUGIN:CreateInventory(entity)

		return entity
	end

	function ENT:Initialize()
		self:SetModel(PLUGIN.model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)

		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:EnableMotion(false)
		end
	end

	function ENT:GetInventory()
		return ix.item.inventories[self.inventoryID]
	end

	function ENT:UpdateNotices()
		self:SetNotices(table.Count(self:GetInventory():GetItems()))
	end

	function ENT:Use(activator)
		if (!activator:IsPlayer() or (activator.ixNextOpen or 0) > CurTime()) then return end

		activator.ixNextOpen = CurTime() + 1
		PLUGIN:OpenBoard(activator, self)
	end

	function ENT:OnRemove()
		if (ix.shuttingDown or self.bKeepInventory or !ix.entityDataLoaded or !self.inventoryID) then return end

		local inventory = self:GetInventory()

		-- the writing plugin keeps the text of documents in tables of its own
		for _, item in pairs(inventory and inventory:GetItems() or {}) do
			if (item.OnRemoved) then
				item:OnRemoved()
			end
		end

		ix.item.inventories[self.inventoryID] = nil

		local query = mysql:Delete("ix_items")
			query:Where("inventory_id", self.inventoryID)
		query:Execute()

		query = mysql:Delete("ix_inventories")
			query:Where("inventory_id", self.inventoryID)
		query:Execute()

		self.bRemoving = true
		PLUGIN:SaveBoards()
	end
else
	ENT.PopulateEntityInfo = true

	local DRAW_DISTANCE = 1024 * 1024
	local SCALE = 0.1

	-- where the cork is on the model
	local LEFT, TOP, WIDTH, HEIGHT = -32, 16, 64, 38

	local PAPERS = {Color(226, 220, 200), Color(214, 204, 176), Color(232, 228, 216)}
	local LINE = Color(70, 66, 60)
	local PIN = Color(176, 28, 24)

	local function DrawPaper(index)
		local column = (index - 1) % PLUGIN.columns
		local row = math.floor((index - 1) / PLUGIN.columns)
		local cellWidth, cellHeight = WIDTH / PLUGIN.columns / SCALE, HEIGHT / PLUGIN.rows / SCALE

		-- nobody pins them perfectly straight, but always the same way
		local x = column * cellWidth + 8 + (index * 7) % 9
		local y = row * cellHeight + 8 + (index * 13) % 15
		local width, height = 62, 92 - (index * 5) % 12

		surface.SetDrawColor(0, 0, 0, 70)
		surface.DrawRect(x + 2, y + 3, width, height)

		surface.SetDrawColor(PAPERS[index % #PAPERS + 1])
		surface.DrawRect(x, y, width, height)

		surface.SetDrawColor(LINE)

		for i = 1, 8 do
			surface.DrawRect(x + 8, y + 8 + i * 8, width - 16 - (index * i * 11) % 20, i == 1 and 4 or 2)
		end

		surface.SetDrawColor(PIN)
		surface.DrawRect(x + width / 2 - 3, y + 3, 6, 6)
	end

	function ENT:Draw()
		self:DrawModel()

		local notices = math.min(self:GetNotices(), PLUGIN.columns * PLUGIN.rows)

		if (notices < 1 or EyePos():DistToSqr(self:GetPos()) > DRAW_DISTANCE) then return end
		-- they can't be seen from behind
		if ((EyePos() - self:GetPos()):Dot(self:GetForward()) < 1) then return end

		local angles = self:GetAngles()
		angles:RotateAroundAxis(angles:Up(), 90)
		angles:RotateAroundAxis(angles:Forward(), 90)

		cam.Start3D2D(self:LocalToWorld(Vector(1.1, LEFT, TOP)), angles, SCALE)
			for i = 1, notices do
				DrawPaper(i)
			end
		cam.End3D2D()
	end

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L("noticeboard"))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L("noticeboardDesc"))
		description:SizeToContents()

		local notices = tooltip:AddRow("notices")
		notices:SetText(L("noticeboardCount", self:GetNotices()))
		notices:SizeToContents()
	end
end
