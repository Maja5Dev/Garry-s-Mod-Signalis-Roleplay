
local PLUGIN = PLUGIN

ENT.Type = "anim"
ENT.PrintName = "Diskette Terminal"
ENT.Category = "Signalis Terminals"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.DisableDuplicator = true
ENT.bNoPersist = true -- the terminals plugin saves these itself

function ENT:SetupDataTables()
	self:NetworkVar("String", 0, "Label")
	self:NetworkVar("String", 1, "Diskette") -- item ID, for the tooltip
end

if (SERVER) then
	-- Stands on the floor facing whoever placed it, or sits flat against a wall.
	function ENT:SpawnFunction(client, trace, class)
		if (!trace.Hit) then return end

		local entity = ents.Create(class)
		local bFloor = math.abs(trace.HitNormal.z) > 0.7

		entity:SetAngles(bFloor and Angle(0, client:EyeAngles().y + 180, 0) or trace.HitNormal:Angle())
		entity:SetPos(trace.HitPos)
		entity:Spawn()
		entity:SetPos(trace.HitPos + trace.HitNormal * (bFloor and -entity:OBBMins().z or -entity:OBBMins().x))
		entity:SetLabel(PLUGIN:GetNewLabel(entity, "Terminal"))

		return entity
	end

	function ENT:Initialize()
		self:SetModel(self.savedModel or ix.config.Get("terminalModel"))
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)

		self.terminalID = self.terminalID or PLUGIN:GetNewID()

		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:EnableMotion(false)
		end
	end

	function ENT:Use(activator)
		if (activator:IsPlayer()) then
			PLUGIN:OpenTerminal(activator, self)
		end
	end

	-- A table with the item ID and item data of the diskette, or nil to empty the drive
	function ENT:SetStoredDiskette(diskette)
		self.diskette = diskette
		self:SetDiskette(diskette and diskette.id or "")
	end

	function ENT:StopMusic()
		if (self.musicSound) then
			self.musicSound:Stop()
		end

		self.musicSound = nil
		self.musicTrack = nil
	end

	function ENT:OnRemove()
		self:StopMusic()
	end
else
	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(self:GetLabel() != "" and self:GetLabel() or L("terminal"))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L("terminalDesc"))
		description:SizeToContents()

		local item = ix.item.list[self:GetDiskette()]
		local status = tooltip:AddRow("status")

		if (!PLUGIN:HasPower(self)) then
			status:SetText(L("terminalNoPower"))
		else
			status:SetText(item and L("terminalInside", item:GetName()) or L("terminalEmpty"))
		end

		status:SizeToContents()
	end
end
