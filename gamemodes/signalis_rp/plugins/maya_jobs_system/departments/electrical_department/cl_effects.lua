local PLUGIN = PLUGIN

-- How machines show from the outside what's going on with them. The models have attachments for this: "status" is where
-- the lamp is and "leak" is where things come out. Models without them just don't have a lamp.

local LAMP_MATERIAL = Material("sprites/light_glow02_add")
local LAMP_DISTANCE = 2000 * 2000
local LAMP_SIZE = 16
local LAMP_COLORS = {
	running = Color(80, 255, 120),
	warning = Color(255, 160, 40),
	fault = Color(255, 40, 30)
}

local EFFECT_DISTANCE = 1500 * 1500
local SMOKE_MATERIAL = "particle/particle_smokegrenade"
local WATER_MATERIAL = "effects/splash2"

function PLUGIN:GetAttachmentPos(entity, name)
	local attachment = entity:GetAttachment(entity:LookupAttachment(name))

	return attachment and attachment.Pos
end

function PLUGIN:DrawLamp(entity, state)
	local color = LAMP_COLORS[state]

	if (!color or EyePos():DistToSqr(entity:GetPos()) > LAMP_DISTANCE) then return end

	-- Broken machines blink
	if (state == "fault" and CurTime() % 1 > 0.5) then return end

	local position = self:GetAttachmentPos(entity, "status")

	if (!position) then return end

	render.SetMaterial(LAMP_MATERIAL)
	render.DrawSprite(position, LAMP_SIZE, LAMP_SIZE, color)

	if (state == "fault") then
		local light = DynamicLight(entity:EntIndex())

		if (light) then
			light.pos = position + entity:GetForward() * 8
			light.r, light.g, light.b = color.r, color.g, color.b
			light.brightness = 1
			light.decay = 1000
			light.size = 160
			light.dietime = CurTime() + 0.1
		end
	end
end

local effects = {}

function effects.steam(emitter, entity, position)
	local puff = emitter:Add(SMOKE_MATERIAL, position)

	if (!puff) then return end

	puff:SetVelocity(entity:GetForward() * math.Rand(50, 90) + VectorRand() * 12)
	puff:SetGravity(Vector(0, 0, 40))
	puff:SetAirResistance(60)
	puff:SetDieTime(math.Rand(0.8, 1.4))
	puff:SetStartAlpha(70)
	puff:SetEndAlpha(0)
	puff:SetStartSize(2)
	puff:SetEndSize(math.Rand(16, 24))
	puff:SetRoll(math.Rand(0, 360))
	puff:SetColor(210, 215, 220)
end

function effects.smoke(emitter, entity, position)
	local puff = emitter:Add(SMOKE_MATERIAL, position)

	if (!puff) then return end

	puff:SetVelocity(entity:GetForward() * 6 + VectorRand() * 6 + Vector(0, 0, 18))
	puff:SetGravity(Vector(0, 0, 14))
	puff:SetDieTime(math.Rand(1.5, 2.5))
	puff:SetStartAlpha(110)
	puff:SetEndAlpha(0)
	puff:SetStartSize(3)
	puff:SetEndSize(math.Rand(14, 22))
	puff:SetRoll(math.Rand(0, 360))
	puff:SetColor(45, 45, 45)
end

-- out of a chimney
function effects.exhaust(emitter, entity, position)
	local puff = emitter:Add(SMOKE_MATERIAL, position)

	if (!puff) then return end

	puff:SetVelocity(Vector(math.Rand(-5, 5), math.Rand(-5, 5), math.Rand(45, 65)))
	puff:SetAirResistance(30)
	puff:SetDieTime(math.Rand(1.2, 2))
	puff:SetStartAlpha(60)
	puff:SetEndAlpha(0)
	puff:SetStartSize(4)
	puff:SetEndSize(math.Rand(16, 26))
	puff:SetRoll(math.Rand(0, 360))
	puff:SetColor(90, 90, 92)
end

function effects.gas(emitter, entity, position)
	local puff = emitter:Add(SMOKE_MATERIAL, position)

	if (!puff) then return end

	puff:SetVelocity(entity:GetForward() * math.Rand(40, 70) + VectorRand() * 15)
	puff:SetGravity(Vector(0, 0, -15)) -- it's heavier than air
	puff:SetAirResistance(80)
	puff:SetDieTime(math.Rand(1, 1.8))
	puff:SetStartAlpha(45)
	puff:SetEndAlpha(0)
	puff:SetStartSize(1.5)
	puff:SetEndSize(math.Rand(18, 28))
	puff:SetRoll(math.Rand(0, 360))
	puff:SetColor(200, 205, 170)
end

function effects.water(emitter, entity, position)
	for _ = 1, 2 do
		local drop = emitter:Add(WATER_MATERIAL, position)

		if (drop) then
			drop:SetVelocity(entity:GetForward() * math.Rand(30, 60) + VectorRand() * 10)
			drop:SetGravity(Vector(0, 0, -600))
			drop:SetDieTime(0.8)
			drop:SetStartAlpha(150)
			drop:SetEndAlpha(60)
			drop:SetStartSize(1.5)
			drop:SetEndSize(2.5)
			drop:SetStartLength(6)
			drop:SetEndLength(10)
			drop:SetCollide(true)
		end
	end
end

-- Seconds between two bursts of an effect
local delays = {
	steam = 0.06,
	smoke = 0.15,
	exhaust = 0.15,
	gas = 0.06,
	water = 0.05,
	sparks = 2.5
}

-- Entities call this from Think for as long as the effect should last. It comes out of "leak" unless they say otherwise
function PLUGIN:EmitEffect(entity, name, attachment)
	if ((entity.nextEffect or 0) > CurTime() or EyePos():DistToSqr(entity:GetPos()) > EFFECT_DISTANCE) then return end

	entity.nextEffect = CurTime() + delays[name] * math.Rand(0.7, 1.3)

	local position = self:GetAttachmentPos(entity, attachment or "leak") or entity:WorldSpaceCenter()

	if (name == "sparks") then
		local effect = EffectData()
		effect:SetOrigin(position)
		effect:SetNormal(entity:GetForward())
		effect:SetMagnitude(1)
		effect:SetScale(1)
		effect:SetRadius(2)
		util.Effect("Sparks", effect)

		return
	end

	local emitter = ParticleEmitter(position)

	if (!emitter) then return end

	effects[name](emitter, entity, position)
	emitter:Finish()
end

-- Entities that are too far away to be networked don't think, so they couldn't stop their loops themselves
hook.Add("NotifyShouldTransmit", "ixElectricalLoops", function(entity, bTransmit)
	if (!bTransmit and entity.UpdateLoop) then
		entity:StopLoop()
	end
end)
