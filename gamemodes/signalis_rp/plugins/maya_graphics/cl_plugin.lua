local PLUGIN = PLUGIN

-- shadows

local SHADOW_TEXTURE = "effects/flashlight/soft"
-- the light of the lamp is already baked into the map, this only adds a bit on top
local SHADOW_BRIGHTNESS = 0.5
local SHADOW_DISTANCE = 600
-- keeps the model of the lamp itself from blocking the light
local SHADOW_NEAR = 12

-- [lamp] = {light, scale, bWanted}
PLUGIN.shadowLamps = PLUGIN.shadowLamps or {}

local function createShadowLight(lamp)
	local light = ProjectedTexture()
	if !IsValid(light) then return end

	light:SetTexture(SHADOW_TEXTURE)
	light:SetColor(lamp.color)
	light:SetBrightness(0)
	light:SetPos(lamp.pos)
	light:SetAngles(lamp.dir:Angle())
	light:SetFOV(lamp.fov)
	light:SetNearZ(SHADOW_NEAR)
	light:SetFarZ(lamp.reach)
	light:SetEnableShadows(true)
	light:Update()

	return light
end

local function isInSight(lamp)
	return !util.TraceLine({
		start = MainEyePos(),
		endpos = lamp.pos + lamp.dir * 4,
		mask = MASK_SOLID_BRUSHONLY
	}).Hit
end

function PLUGIN:UpdateShadowLamps()
	local amount = self:IsEnabled() and ix.option.Get("graphicsShadows", 1) or 0
	local lamps = {}

	if amount > 0 then
		for _, lamp in ipairs(self.nearbyLamps) do
			local bActive = self.shadowLamps[lamp] != nil

			-- the ones that are already on are kept a bit longer, or it would jump around between two lamps
			if lamp.distance < SHADOW_DISTANCE and (bActive or isInSight(lamp)) then
				lamps[#lamps + 1] = {lamp = lamp, score = lamp.distance * (bActive and 0.7 or 1)}
			end
		end

		table.sort(lamps, function(a, b)
			return a.score < b.score
		end)
	end

	for _, slot in pairs(self.shadowLamps) do
		slot.bWanted = false
	end

	for i = 1, math.min(amount, #lamps) do
		local lamp = lamps[i].lamp
		local slot = self.shadowLamps[lamp]

		if slot then
			slot.bWanted = true
		elseif table.Count(self.shadowLamps) < amount then
			-- otherwise it waits until another one has faded out
			local light = createShadowLight(lamp)

			if light then
				self.shadowLamps[lamp] = {light = light, scale = 0, bWanted = true}
			end
		end
	end
end

function PLUGIN:Think()
	for lamp, slot in pairs(self.shadowLamps) do
		local goal = slot.bWanted and 1 or 0

		if slot.scale != goal then
			slot.scale = math.Approach(slot.scale, goal, FrameTime() * 2)
			slot.light:SetBrightness(SHADOW_BRIGHTNESS * slot.scale)
			slot.light:Update()
		elseif goal == 0 then
			slot.light:Remove()
			self.shadowLamps[lamp] = nil
		end
	end
end

timer.Create("ixGraphicsLamps", 0.25, 0, function()
	if !IsValid(LocalPlayer()) then return end

	if PLUGIN:IsEnabled() then
		if !PLUGIN.lamps then
			PLUGIN:LoadLamps()
		end

		PLUGIN:UpdateNearbyLamps()
	else
		PLUGIN.nearbyLamps = {}
	end

	PLUGIN:UpdateShadowLamps()
end)

-- dust

local dustMaterial = Material("particle/particle_glow_04_additive")

local DUST_LAMPS = 4
local DUST_AMOUNT = 14
local DUST_DISTANCE = 450
local DUST_DEPTH = 160
local DUST_ALPHA = 90

local drawColor = Color(255, 255, 255)

local function setDrawColor(color, alpha)
	drawColor.r, drawColor.g, drawColor.b, drawColor.a = color.r, color.g, color.b, alpha
end

local function createDust(lamp)
	local depth = util.TraceLine({
		start = lamp.pos,
		endpos = lamp.pos + lamp.dir * DUST_DEPTH,
		mask = MASK_SOLID_BRUSHONLY
	}).Fraction * DUST_DEPTH

	local angles = lamp.dir:Angle()
	local right, up = angles:Right(), angles:Up()

	lamp.dust = {}

	for i = 1, DUST_AMOUNT do
		local distance = math.Rand(0.1, 0.95) * depth
		local spread = distance * 0.5

		lamp.dust[i] = {
			pos = lamp.pos + lamp.dir * distance + right * math.Rand(-spread, spread) + up * math.Rand(-spread, spread),
			size = math.Rand(0.4, 0.9),
			speed = math.Rand(0.15, 0.4),
			offset = math.Rand(0, 100)
		}
	end
end

local dustPos = Vector()

local function drawDust(lamp, eyePos, time)
	if !lamp.dust then
		createDust(lamp)
	end

	for _, speck in ipairs(lamp.dust) do
		local phase = time * speck.speed + speck.offset

		dustPos:SetUnpacked(
			speck.pos.x + math.sin(phase) * 8,
			speck.pos.y + math.cos(phase * 0.8) * 8,
			speck.pos.z + math.sin(phase * 0.6) * 5
		)

		local distance = dustPos:Distance(eyePos)
		-- also fades out right in front of the eyes, it would be huge there
		local fade = math.Clamp((distance - 15) / 40, 0, 1) * math.Clamp(1 - distance / DUST_DISTANCE, 0, 1)
		local alpha = DUST_ALPHA * fade * (0.5 + math.sin(phase * 2.3) * 0.5)

		if alpha > 1 then
			setDrawColor(lamp.color, alpha)
			render.DrawSprite(dustPos, speck.size, speck.size, drawColor)
		end
	end
end

function PLUGIN:PostDrawTranslucentRenderables(bDepth, bSkybox, b3DSkybox)
	if bDepth or bSkybox or b3DSkybox or !self:IsEnabled() or !ix.option.Get("graphicsDust", true) then return end

	local eyePos = EyePos()
	local time = CurTime()

	render.SetMaterial(dustMaterial)

	for i = 1, math.min(DUST_LAMPS, #self.nearbyLamps) do
		local lamp = self.nearbyLamps[i]

		if lamp.distance < DUST_DISTANCE + DUST_DEPTH then
			drawDust(lamp, eyePos, time)
		end
	end
end

-- the screen

-- how bright something has to be before it bleeds
local BLOOM_DARKEN = 0.55
local ADAPTATION_SPEED = 0.7

local colorModify = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0,
	["$pp_colour_brightness"] = 0,
	["$pp_colour_colour"] = 1,
	["$pp_colour_mulr"] = 0,
	["$pp_colour_mulg"] = 0,
	["$pp_colour_mulb"] = 0
}

local eyes -- how much light they're used to

-- It always goes back to normal after a few seconds, so nobody can see more in the dark than they should
local function drawAdaptation()
	local color = render.GetLightColor(EyePos())
	local light = math.min(math.sqrt((color.x + color.y + color.z) / 3), 1)

	eyes = Lerp(math.min(FrameTime() * ADAPTATION_SPEED, 1), eyes or light, light)

	local difference = light - eyes
	if math.abs(difference) < 0.02 then return end

	colorModify["$pp_colour_contrast"] = 1 + math.Clamp(difference * 0.5, -0.25, 0.35)
	DrawColorModify(colorModify)
end

-- before the pixelation, so the bloom gets pixels like everything else
function PLUGIN:PrePixelationEffect()
	if !self:IsEnabled() then return end

	if ix.option.Get("graphicsAdaptation", true) then
		drawAdaptation()
	end

	local bloom = ix.option.Get("graphicsBloom", 1)

	if bloom > 0 then
		DrawBloom(BLOOM_DARKEN, bloom, 6, 6, 2, 1, 1, 1, 1)
	end
end
