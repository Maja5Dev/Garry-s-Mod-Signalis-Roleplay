
ENT.Type = "anim"
ENT.Base = "ix_maintenance_base"
ENT.PrintName = "Ventilation Unit"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.machineKind = "ventilation"
ENT.powerDemand = 15
ENT.phrase = "maintVentilation"
ENT.modelConfig = "maintenanceVentilationModel"
ENT.filterItem = "air_filter"
ENT.loopSound = "ambient/machines/city_ventpump_loop1.wav"

ENT.Variables = {
	{"Bool", "Enabled", true},
	{"Int", "Fault", 0},
	{"Float", "Condition", 100},
	{"Float", "Filter", 100}
}

if (CLIENT) then
	local FAN_MODEL = "models/signalis_rp/ventilation_fan.mdl"
	local FAN_SPEED = 720 -- degrees per second
	local FAN_ACCELERATION = 240
	local DRAW_DISTANCE = 2000 * 2000

	-- The fans take a moment to get going and to run out, worn ones never reach full speed
	function ENT:UpdateFans()
		local target = 0

		if (self:GetFault() == 0 and self:GetEnabled() and self:GetNetVar("powered", true)) then
			target = FAN_SPEED * math.min(1, 0.4 + self:GetCondition() / 100)
		end

		self.fanSpeed = math.Approach(self.fanSpeed or 0, target, FAN_ACCELERATION * FrameTime())
		self.fanAngle = ((self.fanAngle or 0) + self.fanSpeed * FrameTime()) % 360
	end

	function ENT:Draw()
		self:DrawModel()

		if (EyePos():DistToSqr(self:GetPos()) > DRAW_DISTANCE) then return end

		if (!IsValid(self.fan)) then
			self.fan = ClientsideModel(FAN_MODEL, RENDERGROUP_OPAQUE)

			if (!IsValid(self.fan)) then return end

			self.fan:SetNoDraw(true)
		end

		self:UpdateFans()

		for i = 1, 2 do
			local position = ix.plugin.Get("electrical_department"):GetAttachmentPos(self, "fan" .. i)

			if (position) then
				local angles = self:GetAngles()
				angles:RotateAroundAxis(self:GetForward(), i == 1 and self.fanAngle or -self.fanAngle)

				self.fan:SetPos(position)
				self.fan:SetAngles(angles)
				self.fan:SetupBones()
				self.fan:DrawModel()
			end
		end
	end

	function ENT:OnRemove()
		self:StopLoop()

		if (IsValid(self.fan)) then
			self.fan:Remove()
		end
	end
end
