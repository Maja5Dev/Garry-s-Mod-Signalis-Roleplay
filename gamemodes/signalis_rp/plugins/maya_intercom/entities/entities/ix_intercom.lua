local PLUGIN = PLUGIN

ENT.Type = "anim"
ENT.PrintName = "Intercom"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.bNoPersist = true -- the intercom plugin saves these itself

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

	function ENT:Use(activator)
		if (!activator:IsPlayer() or (activator.ixNextOpen or 0) > CurTime()) then return end

		activator.ixNextOpen = CurTime() + 1
		PLUGIN:OpenIntercom(activator, self)
	end
else
	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L("intercom"))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L("intercomDesc"))
		description:SizeToContents()

		local status = tooltip:AddRow("status")
		status:SetText(L(PLUGIN:HasPower(self) and "intercomReady" or "intercomNoPower"))
		status:SizeToContents()
	end
end
