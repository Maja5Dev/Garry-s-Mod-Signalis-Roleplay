
local PLUGIN = PLUGIN

ENT.Type = "anim"
ENT.PrintName = "Security Camera"
ENT.Category = "Signalis Terminals"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.DisableDuplicator = true
ENT.bNoPersist = true -- the terminals plugin saves these itself

function ENT:SetupDataTables()
	self:NetworkVar("String", 0, "Label")
	self:NetworkVar("String", 1, "Zone")
	self:NetworkVar("Bool", 0, "Broken")
end

if (SERVER) then
	local SPARK_SOUND = "ambient/energy/spark%d.wav"
	local SPARK_DELAY = {4, 12}

	function ENT:SpawnFunction(client, trace, class)
		if (!trace.Hit) then return end

		if (math.abs(trace.HitNormal.z) > 0.7) then
			client:NotifyLocalized("cameraNeedsWall")
			return
		end

		local entity = ents.Create(class)
		entity:SetPos(trace.HitPos)
		entity:SetAngles(trace.HitNormal:Angle() + PLUGIN:GetCameraView(ix.config.Get("cameraModel")).wallAngles)
		entity:Spawn()
		entity:SetLabel(PLUGIN:GetNewLabel(entity, "Camera"))
		entity:SetZone("Facility")

		PLUGIN:RefreshProgram("cameras")

		return entity
	end

	function ENT:Initialize()
		self:SetModel(self.savedModel or ix.config.Get("cameraModel"))
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_NONE)
		self.damageTaken = 0

		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:EnableMotion(false)
		end

		-- What people see through. The camera itself can't be used for that, its lens isn't where its model starts.
		local info = PLUGIN:GetCameraView(self:GetModel())
		local position = LocalToWorld(info.offset, Angle(0, 0, 0), Vector(0, 0, 0), info.angles)
		local viewEntity = ents.Create("ix_security_camera_view")

		if (IsValid(viewEntity)) then
			viewEntity:SetPos(self:GetPos())
			viewEntity:Spawn()
			viewEntity:SetParent(self)
			viewEntity:SetLocalPos(position)
			viewEntity:SetLocalAngles(info.angles)

			self.viewEntity = viewEntity
			self:DeleteOnRemove(viewEntity)
		end
	end

	function ENT:Spark()
		local effect = EffectData()
		effect:SetOrigin(self:WorldSpaceCenter())
		effect:SetMagnitude(2)
		effect:SetScale(1)
		effect:SetRadius(3)
		util.Effect("Sparks", effect)

		self:EmitSound(string.format(SPARK_SOUND, math.random(1, 6)), 65)
	end

	function ENT:OnTakeDamage(damageInfo)
		local health = ix.config.Get("cameraHealth")

		if (health <= 0 or self:GetBroken()) then return end

		self.damageTaken = self.damageTaken + damageInfo:GetDamage()

		if (self.damageTaken < health) then return end

		self:SetBroken(true)
		self:Spark()
		PLUGIN:UpdateCamera(self)

		local attacker = damageInfo:GetAttacker()

		if (IsValid(attacker) and attacker:IsPlayer()) then
			ix.log.Add(attacker, "cameraBroken", self:GetLabel())
		end
	end

	function ENT:Repair()
		self.damageTaken = 0
		self:SetBroken(false)
		PLUGIN:UpdateCamera(self)
	end

	function ENT:Think()
		if (self:GetBroken() and PLUGIN:HasPower(self)) then
			self:Spark()
		end

		self:NextThink(CurTime() + math.Rand(SPARK_DELAY[1], SPARK_DELAY[2]))

		return true
	end

	function ENT:OnRemove()
		for client in pairs(PLUGIN.users) do
			if (IsValid(client) and client.ixCamera == self) then
				client.ixCamera = nil
				client:SetViewEntity(client)
			end
		end

		-- The camera is still in the list until this frame is over
		timer.Simple(0, function()
			PLUGIN:RefreshProgram("cameras")
		end)
	end
else
	ENT.PopulateEntityInfo = true

	-- the lights go out with the picture
	function ENT:Draw()
		self:SetSkin((self:GetBroken() or !PLUGIN:HasPower(self)) and 1 or 0)
		self:DrawModel()
	end

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L("securityCamera"))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L(self:GetBroken() and "securityCameraBroken" or "securityCameraDesc"))
		description:SizeToContents()
	end
end
