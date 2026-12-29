local PLUGIN = PLUGIN

-- What eyes do in real life: they need time to get used to the dark and to bright rooms, can't see colors without light, are
-- dazzled by lamps and keep seeing them for a while after looking away.

-- how much light there has to be, everything between these is measured the way eyes do it (every doubling is one step)
local LIGHT_DARK, LIGHT_BRIGHT = 0.01, 0.5
-- the world in front of the eyes counts as well, not only the place they're in
local LOOK_DISTANCE = 600
local LOOK_WEIGHT = 0.4
-- the game doesn't measure flashlights
local FLASHLIGHT_LEVEL = 0.45

-- how fast they get used to it, per second. In real life the dark takes minutes, that wouldn't be fun
local SPEED_BRIGHT, SPEED_DARK = 0.8, 0.3
-- so a doorway isn't a hard cut, the dark comes slower than the light
local SPEED_BRIGHTEN, SPEED_DARKEN = 4, 1.2

-- how much contrast is lost when the eyes aren't used to the dark at all, and the least that is always left
local DARK_STRENGTH, DARK_MIN = 0.6, 0.5
-- how much more they see once they're used to it. The brightness makes up for the color grading, which turns dark gray black
local LIFT_CONTRAST, LIFT_BRIGHTNESS = 0.8, 0.035
local NOISE_ALPHA = 25

-- darker than this is where the colors go away
local NIGHT_LEVEL = 0.4

local MEASURE_DELAY = 0.1

local GLARE_LAMPS = 8
local GLARE_DISTANCE = 700

-- how far a lamp can move on the screen before it burns into another place, as a part of the height
local BURN_DISTANCE = 0.12
local MAX_AFTERIMAGES = 6

local glow = Material("sprites/light_glow02_add")
local noise = Material("filmgrain/noiseadd")

local MUZZLE_COLOR = Color(255, 215, 140)

local target -- how much light there is
local level -- the same, but smooth
local eyes -- how much light they're used to
local nextMeasure = 0

local lampStates = {} -- [lamp] = {goal, glare, burn, x, y}
local afterimages = {}
local muzzleImage

local lastWeapon, lastClip
local bDebug = false

local colorModify = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0,
	["$pp_colour_brightness"] = 0,
	["$pp_colour_contrast"] = 1,
	["$pp_colour_colour"] = 1,
	["$pp_colour_mulr"] = 0,
	["$pp_colour_mulg"] = 0,
	["$pp_colour_mulb"] = 0
}

local function reset()
	target, level, eyes = nil, nil, nil
	lampStates = {}
	afterimages = {}
	muzzleImage = nil
	lastWeapon, lastClip = nil, nil
end

-- the same at any framerate
local function approach(from, to, speed)
	return Lerp(1 - math.exp(-speed * FrameTime()), from, to)
end

-- the light

local function getLevel(position)
	local color = render.GetLightColor(position)
	local light = math.max(color.x * 0.3 + color.y * 0.59 + color.z * 0.11, 0.0001)

	return math.Clamp(math.log(light / LIGHT_DARK) / math.log(LIGHT_BRIGHT / LIGHT_DARK), 0, 1)
end

local function measureLight(client)
	local eyePos = EyePos()
	local trace = util.TraceLine({
		start = eyePos,
		endpos = eyePos + EyeAngles():Forward() * LOOK_DISTANCE,
		filter = client,
		mask = MASK_OPAQUE
	})

	target = Lerp(LOOK_WEIGHT, getLevel(eyePos), getLevel(trace.HitPos + trace.HitNormal * 8))

	if client:GetNetVar("flashlightModule") or client:FlashlightIsOn() then
		target = math.max(target, FLASHLIGHT_LEVEL)
	end
end

-- the lamps

local function addAfterimage(x, y, color, amount, size)
	local image = {
		x = x, y = y,
		color = color,
		amount = amount,
		size = size,
		start = CurTime(),
		length = 2 + amount * 6
	}

	afterimages[#afterimages + 1] = image

	if #afterimages > MAX_AFTERIMAGES then
		table.remove(afterimages, 1)
	end

	return image
end

-- how much a lamp dazzles, from 0 to 1
local function getGlare(client, lamp)
	local eyePos = EyePos()
	local offset = lamp.pos - eyePos
	local distance = offset:Length()
	if distance > GLARE_DISTANCE or distance < 1 then return 0 end

	local direction = offset / distance
	local center = math.Clamp((direction:Dot(EyeAngles():Forward()) - 0.6) / 0.4, 0, 1)
	-- from behind there's only the lampshade
	local facing = math.Clamp(-direction:Dot(lamp.dir) * 1.5 + 0.2, 0, 1)
	if center <= 0 or facing <= 0 then return 0 end

	local goal = lamp.pos + lamp.dir * 4
	local trace = util.TraceLine({
		start = eyePos,
		endpos = goal,
		filter = client,
		mask = MASK_OPAQUE_AND_NPCS
	})

	-- the model of the lamp itself can be in the way
	if trace.Hit and trace.HitPos:DistToSqr(goal) > 16 * 16 then return 0 end

	return center * center * facing * (1 - distance / GLARE_DISTANCE)
end

local function measureLamps(client)
	for _, state in pairs(lampStates) do
		state.goal = 0
	end

	for i = 1, math.min(GLARE_LAMPS, #PLUGIN.nearbyLamps) do
		local lamp = PLUGIN.nearbyLamps[i]
		local glare = getGlare(client, lamp)

		if glare > 0 then
			lampStates[lamp] = lampStates[lamp] or {glare = 0, burn = 0}
			lampStates[lamp].goal = glare
		end
	end
end

local function releaseBurn(lamp, state)
	if state.burn > 0.15 and ix.option.Get("graphicsAfterimages", true) then
		addAfterimage(state.x, state.y, lamp.color, state.burn, 0.22)
	end

	state.burn = 0
end

local function updateLamps()
	local w, h = ScrW(), ScrH()

	for lamp, state in pairs(lampStates) do
		state.glare = approach(state.glare, state.goal, 8)

		if state.goal > 0 then
			local screen = lamp.pos:ToScreen()
			local x, y = screen.x / w, screen.y / h

			if state.burn > 0 then
				local moveX, moveY = (x - state.x) * w / h, y - state.y

				if moveX * moveX + moveY * moveY > BURN_DISTANCE * BURN_DISTANCE then
					releaseBurn(lamp, state)
				end
			end

			state.x, state.y = x, y
			-- eyes that are used to the dark are more sensitive
			state.burn = math.min(state.burn + state.goal * (1.6 - eyes) * FrameTime() * 0.8, 1)
		else
			releaseBurn(lamp, state)

			if state.glare < 0.01 then
				lampStates[lamp] = nil
			end
		end
	end
end

local function drawGlow(x, y, size, color, scale)
	if scale <= 0 then return end

	surface.SetDrawColor(math.min(color.r * scale, 255), math.min(color.g * scale, 255), math.min(color.b * scale, 255), 255)
	surface.DrawTexturedRect(x - size / 2, y - size / 2, size, size)
end

local function drawGlare(intensity)
	local w, h = ScrW(), ScrH()

	surface.SetMaterial(glow)

	for lamp, state in pairs(lampStates) do
		if state.x then
			local strength = state.glare * (1.5 - eyes) * intensity

			drawGlow(state.x * w, state.y * h, h * (0.6 + strength), lamp.color, strength * 0.5)
		end
	end
end

local inverted = Color(0, 0, 0)

-- The burned part of the eye sees less of the color that was too bright, so bright walls get the opposite color there.
-- In the dark there's nothing to see less of, there it glows a bit instead.
local function drawAfterimages(intensity, night)
	local w, h = ScrW(), ScrH()
	local time = CurTime()

	for i = #afterimages, 1, -1 do
		if time - afterimages[i].start > afterimages[i].length then
			table.remove(afterimages, i)
		end
	end

	if #afterimages == 0 then return end

	surface.SetMaterial(glow)

	render.OverrideBlend(true, BLEND_ONE, BLEND_ONE, BLENDFUNC_REVERSE_SUBTRACT, BLEND_ZERO, BLEND_ONE, BLENDFUNC_ADD)

	for _, image in ipairs(afterimages) do
		local fade = 1 - (time - image.start) / image.length

		drawGlow(image.x * w, image.y * h, h * image.size, image.color, fade * image.amount * 0.6 * intensity)
	end

	render.OverrideBlend(false)

	for _, image in ipairs(afterimages) do
		local fade = 1 - (time - image.start) / image.length

		inverted.r, inverted.g, inverted.b = 290 - image.color.r, 290 - image.color.g, 290 - image.color.b
		drawGlow(image.x * w, image.y * h, h * image.size, inverted, fade * image.amount * 0.35 * night * intensity)
	end
end

-- Shooting in the dark ruins the eyes for a few seconds
-- Not every weapon uses the normal bullets, so it looks at the ammo instead
local function checkMuzzleFlash(client, night)
	local weapon = client:GetActiveWeapon()
	local clip = IsValid(weapon) and weapon:Clip1() or nil
	local bShot = clip and weapon == lastWeapon and lastClip and clip == lastClip - 1 and client:KeyDown(IN_ATTACK)

	lastWeapon, lastClip = weapon, clip

	if !bShot or night <= 0 then return end
	if weapon.GetProcessedValue and weapon:GetProcessedValue("Silencer") then return end

	eyes = math.max(eyes, Lerp(0.35 * night, eyes, 0.8))

	if !ix.option.Get("graphicsAfterimages", true) then return end

	-- only one of them, or automatic weapons would fill the whole screen
	if muzzleImage then
		table.RemoveByValue(afterimages, muzzleImage)
	end

	muzzleImage = addAfterimage(0.5 + math.Rand(-0.01, 0.01), 0.55 + math.Rand(-0.01, 0.01), MUZZLE_COLOR, 0.5 * night, 0.35)
end

-- the screen

local function drawColors(difference, night, lift, intensity)
	local contrast, brightness

	if difference > 0 then
		contrast = 1 + difference * 1.8 * intensity
		brightness = difference * 0.12 * intensity
	else
		contrast = math.max(1 + difference * DARK_STRENGTH * intensity, DARK_MIN)
		brightness = difference * 0.03 * intensity
	end

	colorModify["$pp_colour_contrast"] = contrast + LIFT_CONTRAST * lift
	colorModify["$pp_colour_brightness"] = brightness + LIFT_BRIGHTNESS * lift
	colorModify["$pp_colour_colour"] = 1 - math.min(0.65 * night, 1)
	-- without colors the eyes are better at seeing blue than red
	colorModify["$pp_colour_addr"] = -0.008 * night
	colorModify["$pp_colour_addb"] = 0.01 * night

	DrawColorModify(colorModify)
end

local function drawNight(night)
	-- eyes are slow in the dark, so everything that moves smears
	DrawMotionBlur(0.4, 0.45 * night, 0)

	if noise:IsError() then return end

	local x, y = math.Rand(0, 1), math.Rand(0, 1)

	surface.SetMaterial(noise)
	surface.SetDrawColor(255, 255, 255, NOISE_ALPHA * night)
	surface.DrawTexturedRectUV(0, 0, ScrW(), ScrH(), x, y, x + 1, y + 1)
end

-- Returns how much the bloom should be multiplied with
function PLUGIN:DrawEyes()
	local client = LocalPlayer()

	if !IsValid(client) or !client:Alive() then
		reset()
		return 1
	end

	if nextMeasure < RealTime() or !target then
		nextMeasure = RealTime() + MEASURE_DELAY

		measureLight(client)
		measureLamps(client)
	end

	level = level or target
	level = approach(level, target, target > level and SPEED_BRIGHTEN or SPEED_DARKEN)
	eyes = eyes or level
	eyes = approach(eyes, level, level > eyes and SPEED_BRIGHT or SPEED_DARK)

	local intensity = ix.option.Get("graphicsEyeIntensity", 1)
	local darkness = math.Clamp(1 - level / NIGHT_LEVEL, 0, 1)
	local night = ix.option.Get("graphicsNightVision", true) and math.min(darkness * intensity, 1) or 0

	checkMuzzleFlash(client, darkness)
	updateLamps()

	local bAdaptation = ix.option.Get("graphicsAdaptation", true)
	local difference = bAdaptation and level - eyes or 0
	-- it has to be dark, and the eyes have to be used to it
	local lift = bAdaptation and darkness * math.Clamp(1 - eyes / NIGHT_LEVEL, 0, 1) * intensity or 0

	if night > 0.02 then
		drawNight(night)
	end

	if night > 0.02 or lift > 0.01 or math.abs(difference) > 0.01 then
		drawColors(difference, night, lift, intensity)
	end

	if ix.option.Get("graphicsGlare", true) then
		drawGlare(intensity)
	end

	drawAfterimages(intensity, darkness)

	return 1 + math.max(difference, 0) * 2 * intensity
end

concommand.Add("ix_graphics_eyes", function()
	bDebug = !bDebug
end)

hook.Add("HUDPaint", "ixGraphicsEyesDebug", function()
	if !bDebug or !eyes then return end

	draw.SimpleText(string.format("light %.2f   eyes %.2f   difference %+.2f   afterimages %d   lamps %d", level, eyes,
		level - eyes, #afterimages, table.Count(lampStates)), "DermaLarge", ScrW() / 2, 60, color_white, TEXT_ALIGN_CENTER)
end)
