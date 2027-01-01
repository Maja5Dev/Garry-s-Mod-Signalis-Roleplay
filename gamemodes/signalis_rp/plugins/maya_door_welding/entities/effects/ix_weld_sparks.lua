local GRAVITY = Vector(0, 0, -500)

function EFFECT:Init(data)
	local position, normal = data:GetOrigin(), data:GetNormal()
	local emitter = ParticleEmitter(position)

	if (emitter) then
		for _ = 1, 7 do
			local particle = emitter:Add("effects/spark", position + normal)

			if (particle) then
				particle:SetVelocity((normal + VectorRand() * 0.9) * math.Rand(40, 130))
				particle:SetDieTime(math.Rand(0.3, 0.9))
				particle:SetStartAlpha(255)
				particle:SetEndAlpha(0)
				particle:SetStartSize(math.Rand(0.5, 1))
				particle:SetEndSize(0)
				particle:SetStartLength(math.Rand(2, 5))
				particle:SetEndLength(0)
				particle:SetColor(255, math.random(150, 220), 110)
				particle:SetGravity(GRAVITY)
				particle:SetCollide(true)
				particle:SetBounce(0.4)
			end
		end

		local flash = emitter:Add("sprites/light_glow02_add", position + normal)

		if (flash) then
			flash:SetDieTime(0.12)
			flash:SetStartAlpha(255)
			flash:SetEndAlpha(120)
			flash:SetStartSize(math.Rand(10, 18))
			flash:SetEndSize(6)
			flash:SetColor(190, 220, 255)
		end

		emitter:Finish()
	end

	local light = DynamicLight(data:GetEntity():EntIndex())

	if (light) then
		light.pos = position + normal * 8
		light.r = 170
		light.g = 205
		light.b = 255
		light.brightness = math.Rand(1.5, 3)
		light.size = 220
		light.decay = 1500
		light.dietime = CurTime() + 0.15
	end
end

function EFFECT:Think()
	return false
end

function EFFECT:Render()
end
