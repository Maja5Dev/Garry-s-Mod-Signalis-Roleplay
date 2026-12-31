
ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Wired Lamp"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "lamp"
ENT.powerDemand = 5
ENT.bNeedsWire = true -- unlike other machines, it doesn't work until it's wired up
ENT.phrase = "powerLamp"
ENT.modelConfig = "electricalLampModel"

if (CLIENT) then
	local LIGHT_DISTANCE = 2500 * 2500
	local LIGHT_SIZE = 400

	function ENT:Draw()
		-- The model has a bright bulb painted on, so it's darkened while there's no power. The second skin doesn't glow.
		local bPowered = self:GetNetVar("powered", false)

		self:SetSkin(bPowered and 0 or 1)

		if (!bPowered) then
			render.SetColorModulation(0.3, 0.3, 0.3)
		end

		self:DrawModel()

		if (!bPowered) then
			render.SetColorModulation(1, 1, 1)
		end
	end

	function ENT:Think()
		if (!self:GetNetVar("powered", false) or EyePos():DistToSqr(self:GetPos()) > LIGHT_DISTANCE) then return end

		local light = DynamicLight(self:EntIndex())

		if (light) then
			light.pos = self:WorldSpaceCenter() + self:GetForward() * 8
			light.r = 255
			light.g = 230
			light.b = 190
			light.brightness = 2
			light.decay = 1000
			light.size = LIGHT_SIZE
			light.dietime = CurTime() + 0.2
		end
	end
end
