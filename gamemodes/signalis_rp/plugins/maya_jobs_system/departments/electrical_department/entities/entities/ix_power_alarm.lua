ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Alarm"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "alarm"
ENT.powerDemand = 5
ENT.bNeedsWire = true
ENT.phrase = "powerAlarm"
ENT.modelConfig = "electricalAlarmModel"

ENT.Variables = {
	{"Bool", "Enabled", false}, -- switched on by hand
	{"Bool", "Automatic", true}, -- goes off by itself when a reactor is in danger
	{"Int", "AlarmSound", 1}
}

if (SERVER) then
	local SOUND_LEVEL = 95

	function ENT:ShouldSound()
		if (!self:GetNetVar("powered", false)) then
			return false
		end

		return self:GetEnabled() or (self:GetAutomatic() and ix.plugin.Get("electrical_department"):IsReactorEmergency())
	end

	function ENT:Silence()
		if (self.playing) then
			self:StopSound(self.playing)
			self.playing = nil
		end
	end

	-- The sound is started again every time it ends, so people who come closer later hear it too
	function ENT:Think()
		local bSounding = self:ShouldSound()

		if (self:GetNetVar("sounding", false) != bSounding) then
			self:SetNetVar("sounding", bSounding)
		end

		if (bSounding) then
			local info = ix.plugin.Get("electrical_department").alarmSounds[self:GetAlarmSound()]

			if (self.playing != info.path or self.nextSound <= CurTime()) then
				self:Silence()
				self:EmitSound(info.path, SOUND_LEVEL)

				self.playing = info.path
				self.nextSound = CurTime() + info.length
			end
		else
			self:Silence()
		end

		self:NextThink(CurTime() + 0.1)
		return true
	end

	function ENT:OnRemove()
		self:Silence()
	end
else
	local GLOW_MATERIAL = Material("sprites/light_glow02_add")
	local GLOW_COLOR = Color(255, 40, 25)
	local GLOW_SIZE = 70
	local LIGHT_DISTANCE = 2500 * 2500
	local LIGHT_SIZE = 350
	local LIGHT_OFFSET = 20
	local TURN_SPEED = 6 -- radians per second, about one turn each second

	function ENT:GetStatus()
		if (self:GetNetVar("sounding", false)) then
			return L("powerAlarmSounding")
		end

		return L(self:GetNetVar("powered", false) and "powerStandby" or "powerOff")
	end

	function ENT:GetLampState()
		if (self:GetNetVar("sounding", false)) then
			return "warning"
		end

		return self:GetNetVar("powered", false) and "running" or nil
	end

	-- Where the turning light points right now. Alarms next to each other don't turn together.
	function ENT:GetBeaconDirection()
		local angle = CurTime() * TURN_SPEED + self:EntIndex()

		return self:GetForward() * math.cos(angle) + self:GetRight() * math.sin(angle)
	end

	function ENT:Draw()
		self:SetSkin(self:GetNetVar("sounding", false) and 1 or 0)
		self:DrawModel()
	end

	function ENT:DrawTranslucent()
		local plugin = ix.plugin.Get("electrical_department")
		plugin:DrawLamp(self, self:GetLampState())

		if (!self:GetNetVar("sounding", false)) then return end

		local position = plugin:GetAttachmentPos(self, "beacon")

		if (!position) then return end

		-- Brightest when the light points at whoever looks at it
		local facing = math.max(0, self:GetBeaconDirection():Dot((EyePos() - position):GetNormalized()))
		local size = GLOW_SIZE * (0.3 + 0.7 * facing * facing)

		render.SetMaterial(GLOW_MATERIAL)
		render.DrawSprite(position, size, size, GLOW_COLOR)
	end

	function ENT:Think()
		if (!self:GetNetVar("sounding", false) or EyePos():DistToSqr(self:GetPos()) > LIGHT_DISTANCE) then return end

		local light = DynamicLight(self:EntIndex())

		if (light) then
			local position = ix.plugin.Get("electrical_department"):GetAttachmentPos(self, "beacon") or self:WorldSpaceCenter()

			light.pos = position + self:GetForward() * 10 + self:GetBeaconDirection() * LIGHT_OFFSET
			light.r = 255
			light.g = 30
			light.b = 20
			light.brightness = 3
			light.decay = 1000
			light.size = LIGHT_SIZE
			light.dietime = CurTime() + 0.1
		end
	end
end
