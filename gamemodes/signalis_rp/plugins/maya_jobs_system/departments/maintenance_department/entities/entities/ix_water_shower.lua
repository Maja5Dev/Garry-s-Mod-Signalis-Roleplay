
ENT.Type = "anim"
ENT.Base = "ix_water_sink"
ENT.PrintName = "Shower"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.phrase = "maintShower"
ENT.modelConfig = "maintenanceShowerModel"

ENT.Variables = {
	{"Bool", "Running", false}
}

local REACH = 56 -- how far from the shower the water falls
local HEIGHT = 200

if (SERVER) then
	local RUN_TIME = 90
	local WARM_TIME = 10 -- seconds under warm water until it feels good
	local REFRESHED_TIME = 900
	local COLD_DELAY = 20
	local SWITCH_SOUND = "buttons/lever1.wav"
	local WATER_SOUND = "ambient/water/leak_1.wav"

	function ENT:Use(activator)
		if (!activator:IsPlayer() or (self.nextUse or 0) > CurTime()) then return end

		self.nextUse = CurTime() + 1
		self:EmitSound(SWITCH_SOUND, 60)

		if (!self:GetRunning() and !ix.plugin.Get("maintenance_department"):HasWater()) then
			activator:NotifyLocalized("maintNoWater")
			return
		end

		self:SetRunning(!self:GetRunning())
		self.stopTime = CurTime() + RUN_TIME
	end

	function ENT:Wash(client, plugin)
		if (plugin:IsWaterCold()) then
			if ((client.ixNextColdShower or 0) < CurTime()) then
				client.ixNextColdShower = CurTime() + COLD_DELAY
				client:ViewPunch(Angle(-6, 0, 0))
				plugin:ChillWithWater(client)
			end

			return
		end

		-- Starts over after stepping out for a moment
		if ((client.ixLastShower or 0) < CurTime() - 3) then
			client.ixShowerTime = 0
		end

		client.ixLastShower = CurTime()
		client.ixShowerTime = client.ixShowerTime + 1

		if (client.ixShowerTime == WARM_TIME) then
			if (client.RemoveHealthStatus) then
				client:RemoveHealthStatus("chilled")
			end

			plugin:GiveStatus(client, "refreshed", REFRESHED_TIME, "maintReasonShower")
		end
	end

	function ENT:Think()
		local plugin = ix.plugin.Get("maintenance_department")

		if (self:GetRunning() and ((self.stopTime or 0) < CurTime() or !plugin:HasWater())) then
			self:SetRunning(false)
		end

		if (self:GetRunning() != (self.loop != nil)) then
			if (self.loop) then
				self.loop:Stop()
				self.loop = nil
			else
				self.loop = CreateSound(self, WATER_SOUND)
				self.loop:Play()
			end
		end

		if (self:GetRunning()) then
			local position = self:WorldSpaceCenter()

			for _, client in ipairs(player.GetAll()) do
				local offset = client:GetPos() - position

				if (client:GetCharacter() and client:Alive() and offset:Length2DSqr() <= REACH * REACH
				and offset.z < 0 and offset.z > -HEIGHT) then
					self:Wash(client, plugin)
				end
			end
		end

		self:NextThink(CurTime() + 1)

		return true
	end

	function ENT:OnRemove()
		if (self.loop) then
			self.loop:Stop()
		end
	end
else
	local DROPS = 6
	local DRAW_DISTANCE = 1200 * 1200

	function ENT:Think()
		if (!self:GetRunning() or (self.nextDrops or 0) > CurTime()
		or EyePos():DistToSqr(self:GetPos()) > DRAW_DISTANCE) then return end

		self.nextDrops = CurTime() + 0.05

		local position = ix.plugin.Get("electrical_department"):GetAttachmentPos(self, "water") or self:WorldSpaceCenter()
		local emitter = ParticleEmitter(position)

		if (!emitter) then return end

		for _ = 1, DROPS do
			local offset = VectorRand() * REACH * 0.5
			offset.z = 0

			local drop = emitter:Add("effects/splash2", position + offset)

			if (drop) then
				drop:SetVelocity(Vector(0, 0, -200))
				drop:SetGravity(Vector(0, 0, -600))
				drop:SetDieTime(0.6)
				drop:SetStartAlpha(120)
				drop:SetEndAlpha(40)
				drop:SetStartSize(1.5)
				drop:SetEndSize(2)
				drop:SetStartLength(8)
				drop:SetEndLength(14)
				drop:SetCollide(true)
			end
		end

		emitter:Finish()
	end
end
