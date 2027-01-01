local PLUGIN = PLUGIN

-- Things at the corner of your eye. They stand where it's dark, right at the edge of the view, and are gone as soon as you
-- look at them. Only this client ever knows about them, nothing in here is sent anywhere.
--
-- How bad it gets depends on the "madness", from 0 to 1. It comes from sanity, persona degradation, bioresonant sickness and
-- sleep deprivation. Being alone in the dark makes it worse, and gives even sane people a very small one.

ix.option.Add("sanityPeripheral", ix.type.bool, true, {
	category = "Visual Effects"
})

local MAX_LIGHT = 0.14 -- brighter places than this don't count as dark at all
local DREAD_TIME = 240 -- seconds alone in the dark until the dread is at its worst
local DREAD_MADNESS = 0.14 -- what the worst dread does to someone who is completely sane

local VANISH_TIME = 0.14 -- how long a figure stays after you looked at it, just enough to doubt it
local STALKER_VANISH_TIME = 0.6 -- the one who follows you wants to be seen
local STRIDE = 78

local NPC = "eternalis/environment/npc/"
local PLAYER = "eternalis/environment/player/"
local METAL = "eternalis/environment/mechanics/metal/"

-- Source can only place mono sounds in the world, stereo ones always play in your head
local worldSounds = {
	breath = {NPC .. "monster_breath_slow.wav", NPC .. "monster_breath_fast.wav"},
	sob = {PLAYER .. "cry_01.wav", PLAYER .. "cry_02.wav", PLAYER .. "cry_03.wav"},
	knock = {METAL .. "hit.wav", METAL .. "drop.wav", "physics/metal/metal_box_impact_soft2.wav"},
	creature = {NPC .. "creature_suffering.wav", NPC .. "creature_down.wav"},
	chain = {"eternalis/environment/mechanics/chain/chain_noises.wav"},
	hit = {PLAYER .. "hurt/splat/splat_hit_deep.wav", PLAYER .. "hurt/splat/splat_hit_short.wav"},
	handle = {"doors/default_locked.wav", "doors/latchlocked2.wav"},
	latch = {"doors/door_latch3.wav", "doors/default_move.wav"},
	step = {
		"player/footsteps/concrete1.wav", "player/footsteps/concrete2.wav",
		"player/footsteps/concrete3.wav", "player/footsteps/concrete4.wav"
	}
}

local headSounds = {
	voices = {NPC .. "ghost_speech.wav", NPC .. "halucinations.wav"},
	far = {
		NPC .. "growl_far/growl_far_01.wav", NPC .. "growl_far/growl_far_03.wav", NPC .. "growl_far/growl_far_05.wav",
		NPC .. "scream_far/scream_far_02.wav", NPC .. "scream_far/scream_far_04.wav"
	},
	gone = {NPC .. "ghost_dissapear.wav"},
	god = {"eternalis/horror/GOD LOVES YOU.mp3"}, -- 10 seconds
	seen = {"eternalis/ui/sudden_impact_muffled.wav"},
	close = {"eternalis/ui/sudden_impact_short_bass.wav", "eternalis/ui/sudden_impact_long_synth.wav"},
	growl = {
		NPC .. "growl_close/growl_close_01.wav", NPC .. "growl_close/growl_close_02.wav", NPC .. "growl_close/growl_close_03.wav",
		NPC .. "growl_close/growl_close_04.wav", NPC .. "growl_close/growl_close_05.wav"
	},
	screech = {NPC .. "creature_screech.wav"},
	attack = {NPC .. "ghost_attack.wav"},
	flatline = {"eternalis/player/death/flatline.wav"}
}

local installed = {}
local getLoudness

local function pickSound(sounds)
	installed[sounds] = installed[sounds] or PLUGIN.GetInstalledSounds(sounds)

	return installed[sounds][math.random(#installed[sounds])]
end

local function playAt(name, position, level, volume, pitch)
	local path = pickSound(worldSounds[name])

	if path then
		sound.Play(path, position, level, pitch or math.random(90, 105), math.min(volume * getLoudness(), 1))
	end
end

local headSound

-- everything gets louder with the pressure, see cl_buildup.lua
function getLoudness()
	return Lerp(PLUGIN:GetPressure(), 0.7, 1.25)
end

local function playInHead(name, volume, length, pitch)
	local path = pickSound(headSounds[name])
	if !path then return end

	if headSound then
		headSound:Stop()
	end

	headSound = CreateSound(LocalPlayer(), path)
	headSound:PlayEx(math.min(volume * getLoudness(), 1), pitch or math.random(88, 100))
	headSound:FadeOut(length)
end

-- how mad you are

local madness, dread = 0, 0

local function getLight(position)
	local color = render.GetLightColor(position)

	return color.x * 0.3 + color.y * 0.59 + color.z * 0.11
end

-- 1 is pitch black, 0 is lit
local function getDarkness(position)
	return 1 - math.Clamp(getLight(position) / MAX_LIGHT, 0, 1)
end

local function isAlone(client)
	for _, other in ipairs(player.GetAll()) do
		if other != client and other:Alive() and !other:IsDormant() and !other:GetNoDraw()
		and other:GetPos():DistToSqr(client:GetPos()) < 600 * 600 then
			return false
		end
	end

	return true
end

local function getStatusMadness()
	local worst = 0

	for _, status in ipairs(LocalHealthStatuses or {}) do
		if status.name == PLUGIN.PERSONA or status.name == PLUGIN.SICKNESS then
			-- nothing below 40%
			worst = math.max(worst, ((status.level or 0) - 40) / 60)
		elseif status.name == "exhausted" then
			worst = math.max(worst, 0.35)
		elseif status.name == "very_tired" then
			worst = math.max(worst, 0.12)
		end
	end

	return worst
end

local function updateMadness(client)
	if !client:Alive() or !client:GetCharacter() or client:GetMoveType() == MOVETYPE_NOCLIP and !client:InVehicle() then
		madness, dread = 0, 0
		return
	end

	local bDark = getDarkness(client:EyePos()) > 0.5

	if ix.config.Get("sanityDread", true) and bDark and isAlone(client) then
		dread = math.min(dread + 1 / DREAD_TIME, 1)
	else
		-- light and company help a lot faster
		dread = math.max(dread - 1 / 20, 0)
	end

	local sanity = client:GetSanity() or PLUGIN.MAX_SANITY
	local base = math.Clamp(math.max((50 - sanity) / 50, getStatusMadness()), 0, 1)

	madness = math.Clamp(base * (0.9 + dread * 0.1) + dread * DREAD_MADNESS, 0, 1)
end

function PLUGIN:GetMadness()
	return madness, dread
end

-- finding a place for them

local function getHalfFOV(client)
	-- the FOV of players is the one of a 4:3 screen
	local wide = ScrW() / ScrH() / (4 / 3)

	return math.deg(math.atan(math.tan(math.rad(client:GetFOV() * 0.5)) * wide))
end

local function isVisible(client, position)
	return !util.TraceLine({
		start = client:EyePos(),
		endpos = position,
		filter = client,
		mask = MASK_OPAQUE
	}).Hit
end

local HEAD = Vector(0, 0, 60)

-- the floor below a position where a person fits, or nil
local function getFloor(client, position)
	local trace = util.TraceLine({
		start = position,
		endpos = position - Vector(0, 0, 220),
		filter = client,
		mask = MASK_PLAYERSOLID
	})

	if !trace.Hit or trace.StartSolid or trace.HitNormal.z < 0.7 then return end

	local floor = trace.HitPos
	local hull = util.TraceHull({
		start = floor + Vector(0, 0, 4),
		endpos = floor + Vector(0, 0, 5),
		mins = Vector(-14, -14, 0),
		maxs = Vector(14, 14, 66),
		filter = client,
		mask = MASK_PLAYERSOLID
	})

	if !hull.StartSolid and !hull.Hit then
		return floor
	end
end

-- the darkest place out of a few random ones. from and to: part of the half FOV, 1 is the edge of the screen
-- bAnyLight: it doesn't have to be dark there
local function findSpot(client, from, to, near, far, bAnyLight)
	local eye = client:EyePos()
	local yaw = client:EyeAngles().y
	local half = getHalfFOV(client)
	local best, bestScore, bestDarkness

	for i = 1, 12 do
		local side = math.random(2) == 1 and 1 or -1
		local direction = Angle(0, yaw + side * half * math.Rand(from, to), 0):Forward()
		local distance = math.Rand(near, far)
		local trace = util.TraceLine({
			start = eye,
			endpos = eye + direction * distance,
			filter = client,
			mask = MASK_PLAYERSOLID
		})
		local reached = distance * trace.Fraction - 24

		if reached < near then continue end

		local floor = getFloor(client, eye + direction * reached)

		if floor and isVisible(client, floor + HEAD) then
			local darkness = getDarkness(floor + Vector(0, 0, 40))
			local score = darkness + math.Rand(0, 0.25)

			if !best or score > bestScore then
				best, bestScore, bestDarkness = floor, score, darkness
			end
		end
	end

	-- the light only stops protecting you once you're really gone
	if best and (bAnyLight or bestDarkness > 0.35 or madness > 0.85) then
		return best, bestDarkness
	end
end

-- walks sideways from a visible spot until something blocks the view, so half of the body is behind a corner
local function findCorner(client, spot)
	local right = (spot - client:EyePos()):Angle():Right()
	right.z = 0
	right:Normalize()

	for _, side in ipairs({1, -1}) do
		for step = 12, 120, 12 do
			if !isVisible(client, spot + right * step * side + HEAD) then
				-- the edge is somewhere in the last step
				return spot + right * (step - 4) * side, right * -side
			end
		end
	end
end

-- a random place around you that you aren't looking at
local function getBehind(client, near, far)
	local eye = client:EyePos()
	local direction = Angle(0, client:EyeAngles().y + 180 + math.random(-55, 55), 0):Forward()
	local trace = util.TraceLine({
		start = eye,
		endpos = eye + direction * math.Rand(near, far),
		filter = client,
		mask = MASK_SOLID_BRUSHONLY
	})

	return trace.HitPos - direction * 8
end

-- the figures

local figures = {} -- only a crowd has more than one
local lastModel

-- anyone from the server's classes, and sometimes yourself
local function pickModel(client)
	if math.random() < 0.15 + madness * 0.25 then
		return client:GetModel(), client:GetSkin()
	end

	local models = {}

	for _, class in pairs(ix.class.list) do
		for _, info in ipairs(class.models or {}) do
			if info.mdl and info.mdl != lastModel and util.IsValidModel(info.mdl) then
				table.insert(models, info)
			end
		end
	end

	local info = models[math.random(#models)]
	if !info then return client:GetModel(), client:GetSkin() end

	lastModel = info.mdl

	return info.mdl, tonumber(info.skin) or 0
end

local function playSequence(model, names)
	for _, name in ipairs(names) do
		local sequence = model:LookupSequence(name)

		if sequence > 0 then
			model:ResetSequence(sequence)
			return
		end
	end
end

local function removeFigure(figure)
	if IsValid(figure.model) then
		figure.model:Remove()
	end

	table.RemoveByValue(figures, figure)
end

local function removeFigures()
	for i = #figures, 1, -1 do
		removeFigure(figures[i])
	end
end

local function createFigure(client, position, darkness, info)
	-- nothing replaces the one that is about to get you
	if figures[1] and figures[1].tackle then return false end

	if !info.bCrowd then
		removeFigures()
	end

	local path, skin = info.path, info.skin

	if !path then
		path, skin = pickModel(client)
	end

	local model = ClientsideModel(path, RENDERGROUP_OTHER)
	if !IsValid(model) then return false end

	model:SetNoDraw(true)
	model:SetSkin(skin)
	model:SetPos(position)
	model:SetAngles(Angle(0, info.poses and math.random(360) or (client:GetPos() - position):Angle().y, 0))

	playSequence(model, info.poses or info.velocity and {"run_all_01", "run_all_panicked_01"}
		or math.random(4) == 1 and {"idle_all_cower", "idle_all_scared", "idle_all_01"}
		or {"idle_all_01", "idle_all_02"})

	info.model = model
	info.alpha = 0
	-- hard to see: only an outline where it's a bit lit, a slightly different black where it's dark
	info.maxAlpha = info.bStalker and Lerp(darkness, 0.65, 0.9) or Lerp(darkness, 0.22, 0.8)
	info.finish = CurTime() + (info.length or math.Rand(4, 6 + madness * 10))
	info.eyes = madness > 0.6 and darkness > 0.6 and math.random(3) == 1

	table.insert(figures, info)

	return info
end

-- one of them is always the same person, and closer every time you catch it: {path, skin, distance}
local stalker

local function getStalkerLimit()
	return PLUGIN:GetPressure() < 0.62 and 650 or 0
end

local function stalkerSeen(client, position)
	if !stalker then return end

	-- it only comes really close at the end
	stalker.distance = math.max(stalker.distance - 170, getStalkerLimit())

	-- the loud one is only for the tackle at the end
	local near = 1 - math.Clamp(stalker.distance / 1200, 0, 1)
	playInHead("seen", 0.2 + near * 0.25, 4)

	-- then it runs, towards you
	for i = 1, 3 + math.floor(near * 4) do
		timer.Simple(0.4 + i * 0.2, function()
			if IsValid(client) then
				playAt("step", client:GetPos() + (position - client:GetPos()) * (1 - i * 0.06), 68, 0.3 + near * 0.4, 80)
			end
		end)
	end

	-- it can't get any closer than this, so now it's behind you. Then it keeps its distance again for a while
	if stalker.distance < 300 then
		stalker.distance = 800

		timer.Simple(1.6, function()
			if IsValid(client) and client:Alive() then
				playAt("breath", getBehind(client, 30, 45), 60, 0.7, 78)
			end
		end)
	end
end

local function getViewAngle(position)
	local direction = position - EyePos()
	direction:Normalize()

	return math.deg(math.acos(math.Clamp(direction:Dot(EyeVector()), -1, 1)))
end

-- the end: it stands there, runs at you, and is on top of you half a second before you faint
local TACKLE_FALL = 0.5 -- seconds between the tackle and fainting
local TACKLE_TURN = 0.45 -- how long before the tackle your head turns to it
local TACKLE_SPEED = 430
local TACKLE_REACH = 30

local function hitByTackle(client)
	local path = pickSound(headSounds.close)

	playInHead("screech", 1, 2)
	playAt("hit", client:EyePos(), 75, 1, 80)

	if path then
		surface.PlaySound(path)
	end

	if ix.option.Get("sanityScreenEffects", true) then
		util.ScreenShake(client:GetPos(), 14, 10, 0.8, 100)
	end
end

local function updateTackle(client, figure)
	local model, tackle = figure.model, figure.tackle
	local time = CurTime()

	-- fainting removes it, the time is only for when that didn't happen
	if !client:Alive() or client:InVehicle() or time > tackle.contact + TACKLE_FALL + 0.5 then
		removeFigure(figure)
		return
	end

	local position = model:GetPos()
	local direction = client:GetPos() - position
	direction.z = 0

	-- it can end up exactly inside of you
	if direction:LengthSqr() < 1 then
		direction = -client:EyeAngles():Forward()
		direction.z = 0
	end

	direction:Normalize()

	local goal = client:GetPos() - direction * TACKLE_REACH
	local remaining = tackle.contact - time
	local lean = 0

	if remaining <= 0 then
		if !tackle.bHit then
			tackle.bHit = true
			hitByTackle(client)
		end

		-- falls over together with you
		lean = math.min(-remaining / TACKLE_FALL, 1) * 40
		model:SetPos(goal)
	elseif remaining <= position:Distance(goal) / TACKLE_SPEED or tackle.bRunning then
		if !tackle.bRunning then
			tackle.bRunning = true
			playSequence(model, {"run_all_01", "run_all_panicked_01"})
			model:SetPoseParameter("move_x", 1)
		end

		-- as fast as it takes to be there in time, running away doesn't help
		model:SetPos(LerpVector(math.min(FrameTime() / remaining, 1), position, goal))

		if tackle.nextStep < time then
			tackle.nextStep = time + 0.19
			playAt("step", position, 78, 0.9, 72)
		end
	end

	model:SetAngles(Angle(lean, direction:Angle().y, 0))
	model:FrameAdvance(FrameTime())

	figure.alpha = math.Approach(figure.alpha, 1, FrameTime() * 2)
end

local function updateFigure(client, figure)
	if figure.tackle then
		updateTackle(client, figure)
		return
	end

	local model = figure.model
	local center = model:GetPos() + HEAD
	local angle = getViewAngle(center)
	local half = getHalfFOV(client)
	local target = 0

	if figure.velocity then
		model:SetPos(model:GetPos() + figure.velocity * FrameTime())
	elseif !figure.poses then
		-- it always faces you
		model:SetAngles(Angle(0, (client:GetPos() - model:GetPos()):Angle().y, 0))
	end

	-- you can hear where it is
	if figure.bStalker and figure.nextBreath < CurTime() then
		figure.nextBreath = CurTime() + Lerp(figure.near, 4.5, 3.1)
		playAt("breath", center, 66 + figure.near * 8, 0.35 + figure.near * 0.4, math.random(68, 76))
	end

	if figure.bRush then
		local toClient = client:GetPos() - model:GetPos()

		-- gone right before it gets you, only the last one doesn't stop. See updateTackle
		if toClient:LengthSqr() < 220 * 220 then
			playInHead("gone", 0.2, 2)
			removeFigure(figure)
			return
		end

		figure.velocity = toClient:GetNormalized() * figure.speed
		model:SetAngles(Angle(0, toClient:Angle().y, 0))
	end

	model:FrameAdvance(FrameTime())

	-- too close to the middle of the view, or you walked up to it
	if !figure.bStare and !figure.vanish and (angle < half * 0.45 or center:DistToSqr(client:EyePos()) < 110 * 110) then
		figure.vanish = CurTime() + (figure.bStalker and STALKER_VANISH_TIME or VANISH_TIME)

		if figure.bStalker then
			stalkerSeen(client, model:GetPos())
		end

		if madness > 0.5 and math.random(4) == 1 then
			playInHead("gone", 0.12, 2)
		end
	end

	if figure.vanish then
		if figure.vanish < CurTime() then
			removeFigure(figure)
			return
		end

		target = figure.maxAlpha
	elseif figure.finish > CurTime() then
		target = (figure.bStare or figure.bStalker) and figure.maxAlpha or figure.maxAlpha * math.Clamp((angle / half - 0.45) / 0.25, 0, 1)
	elseif figure.alpha <= 0.01 or angle > half + 10 then
		removeFigure(figure)
		return
	end

	-- slowly fades in so there's no pop, anything sudden at the edge of the view gets noticed
	figure.alpha = math.Approach(figure.alpha, target, FrameTime() * (figure.fadeSpeed or 0.6))
end

local eyeMaterial = Material("sprites/light_glow02_add")

local function drawFigure(figure)
	local model = figure.model

	render.SuppressEngineLighting(true)
	render.SetLightingOrigin(model:GetPos())
	render.ResetModelLighting(0.022, 0.02, 0.024)
	render.SetColorModulation(0.5, 0.5, 0.5)
	render.SetBlend(figure.alpha)
		model:SetupBones()
		model:DrawModel()
	render.SetBlend(1)
	render.SetColorModulation(1, 1, 1)
	render.SuppressEngineLighting(false)

	if figure.eyes then
		local attachment = model:LookupAttachment("eyes")
		local eyes = attachment > 0 and model:GetAttachment(attachment)

		if eyes then
			local right = eyes.Ang:Right() * 1.4

			render.SetMaterial(eyeMaterial)
			render.DrawSprite(eyes.Pos + right, 2.5, 2.5, Color(190, 40, 30, figure.alpha * 130))
			render.DrawSprite(eyes.Pos - right, 2.5, 2.5, Color(190, 40, 30, figure.alpha * 130))
		end
	end
end

hook.Add("PostDrawTranslucentRenderables", "ixPeripheralFigure", function(bDepth, bSkybox, b3DSkybox)
	if bDepth or bSkybox or b3DSkybox then return end

	for i = #figures, 1, -1 do
		local figure = figures[i]

		if !IsValid(figure.model) then
			table.remove(figures, i)
			continue
		end

		-- cameras and mirrors draw the world more than once per frame
		if figure.frame != FrameNumber() then
			figure.frame = FrameNumber()
			updateFigure(LocalPlayer(), figure)
		end

		if IsValid(figure.model) and figure.alpha > 0.01 then
			drawFigure(figure)
		end
	end
end)

local eyes -- a pair of them, far away in the dark: {position, start, length, nextBlink, closing}
local EYE_COLOR = Color(200, 170, 150)

local function drawEyes()
	local client = LocalPlayer()
	local time = CurTime()
	local toEyes = eyes.position - EyePos()

	if !eyes.closing and (time > eyes.start + eyes.length or getViewAngle(eyes.position) < getHalfFOV(client) * 0.3
	or toEyes:LengthSqr() < 300 * 300) then
		eyes.closing = time
	end

	-- the lids: 1 is open
	local open = math.Clamp((time - eyes.start) / 1.5, 0, 1)

	if eyes.closing then
		open = 1 - (time - eyes.closing) / 0.12

		if open <= 0 then
			eyes = nil
			return
		end
	elseif time > eyes.nextBlink then
		open = math.min(open, math.abs(time - eyes.nextBlink - 0.1) / 0.1)

		if time > eyes.nextBlink + 0.2 then
			eyes.nextBlink = time + math.Rand(1.5, 5)
		end
	end

	-- the same size on the screen everywhere, otherwise they would be gone at this distance
	local size = toEyes:Length() * 0.006
	local right = toEyes:Angle():Right() * size * 0.55
	local color = ColorAlpha(EYE_COLOR, 70 * open)

	render.SetMaterial(eyeMaterial)
	render.DrawSprite(eyes.position + right, size, size * open, color)
	render.DrawSprite(eyes.position - right, size, size * open, color)
end

hook.Add("PostDrawTranslucentRenderables", "ixPeripheralEyes", function(bDepth, bSkybox, b3DSkybox)
	if eyes and !bDepth and !bSkybox and !b3DSkybox then
		drawEyes()
	end
end)

-- what can happen. Each one returns true if it did, otherwise another one gets a try

local shade -- a shape that's only on the edge of the screen: {side, y, yaw, start, length}
local echoEnd, echoSteps, echoDistance, echoStopped = 0, {}, 0, true
local stareEnd = 0
local blackout -- {start, cuts, length}
local lapseEnd = 0
local lamp -- when the flashlight fails: {start, length, seed}

-- how close things dare to come, they keep their distance at first
local function getNearest(far, near)
	return Lerp(math.min(PLUGIN:GetPressure() / 0.65, 1), far, near)
end

local function Watcher(client)
	local spot, darkness = findSpot(client, 0.74, 0.97, getNearest(500, 220), 1300)

	return spot != nil and createFigure(client, spot, darkness, {})
end

local function Stalker(client)
	if !stalker then
		local path, skin = pickModel(client)

		stalker = {path = path, skin = skin, distance = 1200}
	end

	local spot, darkness = findSpot(client, 0.6, 0.95, math.max(stalker.distance - 250, 130), stalker.distance, true)

	-- most rooms are smaller than that
	if !spot then
		spot, darkness = findSpot(client, 0.6, 0.95, 150, math.max(stalker.distance, 400), true)
	end

	if !spot then return false end

	local near = 1 - math.Clamp(stalker.distance / 1200, 0, 1)

	-- a few heavy steps, something dragging behind them, and then it's there
	for i = 0, 2 do
		timer.Simple(i * 0.65, function()
			playAt("step", spot, 70, 0.35 + near * 0.35, 65)
		end)
	end

	playAt("chain", spot, 68, 0.25 + near * 0.3, 70)

	local figure = createFigure(client, spot, darkness, {bStalker = true, near = near, nextBreath = CurTime() + 2, path = stalker.path, skin = stalker.skin})
	if !figure then return false end

	-- louder and deeper the closer it is. Looking at it cuts it off
	playInHead("god", 0.25 + near * 0.45, 9, Lerp(near, 100, 78))
	PLUGIN:ShowBigText()

	return true
end

-- someone walks by, far away
local function Passer(client)
	local spot, darkness = findSpot(client, 0.65, 0.95, 600, 1600)
	if !spot then return false end

	local direction = (spot - client:EyePos()):Angle():Right() * (math.random(2) == 1 and 1 or -1)
	direction.z = 0

	local figure = createFigure(client, spot, darkness, {velocity = direction * 65, length = math.Rand(2.5, 4), fadeSpeed = 1})
	if !figure then return false end

	playSequence(figure.model, {"walk_all"})
	figure.model:SetAngles(direction:Angle())
	figure.model:SetPoseParameter("move_x", 1)

	return true
end

-- slow steps somewhere else in the building, until they notice that you listen
local function Steps(client)
	local start = getBehind(client, 700, 1500)
	local direction = Angle(0, math.random(360), 0):Forward() * 45

	for i = 0, math.random(5, 9) do
		timer.Simple(i * 0.62, function()
			playAt("step", start + direction * i, 74, 0.35, 78)
		end)
	end

	return true
end

local function Peeker(client)
	local spot, darkness = findSpot(client, 0.65, 0.95, getNearest(450, 160), 1000)
	local corner = spot and findCorner(client, spot)

	return corner != nil and createFigure(client, corner, darkness, {fadeSpeed = 1})
end

-- someone sits slumped on the floor
local function Body(client)
	local spot, darkness = findSpot(client, 0.6, 0.92, 160, 700)

	return spot != nil and createFigure(client, spot, darkness, {
		poses = {"zombie_slump_idle_01", "zombie_slump_idle_02", "idle_all_cower"},
		length = math.Rand(6, 14)
	})
end

-- only two dim points that blink now and then, too far away to be sure. They close when you look at them
local function Eyes(client)
	if eyes then return false end

	local spot, darkness = findSpot(client, 0.45, 0.9, 450, 1600)
	if !spot or darkness < 0.6 then return false end

	eyes = {
		position = spot + Vector(0, 0, math.random(3) == 1 and 18 or 62), -- some of them are on all fours
		start = CurTime(),
		length = math.Rand(6, 16),
		nextBlink = CurTime() + math.Rand(1.5, 4)
	}

	return true
end

-- runs out from behind a corner and is gone again
local function Crosser(client)
	local spot, darkness = findSpot(client, 0.7, 0.95, 260, 900)
	if !spot then return false end

	local corner, away = findCorner(client, spot)
	if !corner then return false end

	local start = corner - away * 30
	local figure = createFigure(client, start, darkness, {velocity = away * math.random(240, 320), length = math.Rand(0.5, 0.9), fadeSpeed = 6})
	if !figure then return false end

	figure.model:SetAngles(away:Angle())
	figure.model:SetPoseParameter("move_x", 1)

	for i = 0, 3 do
		timer.Simple(i * 0.16, function()
			playAt("step", start + away * i * 45, 62, 0.35, 115)
		end)
	end

	return true
end

local function Shade(client)
	if getDarkness(client:EyePos()) < 0.3 and madness < 0.8 then return false end

	shade = {
		side = math.random(2) == 1 and 1 or -1,
		yaw = client:EyeAngles().y,
		y = math.Rand(0.35, 0.55),
		start = CurTime(),
		length = math.Rand(3, 8)
	}

	return true
end

-- something walks right behind you, in step with you, and takes one step too many when you stop
local function Echo()
	if echoEnd > CurTime() then return false end

	echoEnd = CurTime() + math.Rand(20, 45)

	return true
end

local function Breath(client)
	local position = getBehind(client, 40, 90)

	playAt("breath", position, 58, 0.4 + madness * 0.25, math.random(80, 95))

	return true
end

local function Sob(client)
	playAt("sob", getBehind(client, 500, 1400), 72, 0.35, math.random(85, 95))

	return true
end

-- three knocks, always the same rhythm
local function Knock(client)
	local position = getBehind(client, getNearest(800, 200), getNearest(1500, 700))

	for i = 0, 2 do
		timer.Simple(i * 0.42, function()
			playAt("knock", position, 70, 0.4, 80)
		end)
	end

	return true
end

local function Creature(client)
	playAt("creature", getBehind(client, 500, 1200), 72, 0.4, math.random(75, 90))

	return true
end

local function Voices()
	playInHead("voices", 0.08 + madness * 0.17, 8)

	return true
end

local function Far()
	playInHead("far", 0.1 + madness * 0.1, 9)

	return true
end

local function randomPhrase(name, count, elsterCount)
	return PLUGIN:GetPhrase(name, math.random(PLUGIN:GetPhraseCount(count, elsterCount)), count)
end

local function Whisper(client)
	if !ix.config.Get("sanityWhispers", true) then return false end

	local name = client:GetCharacter():GetName():match("^%S+") or ""

	chat.AddText(Color(140, 125, 145), L("sanityWhisper", L(randomPhrase("sanityWhisper", 12, 4), name)))

	return true
end

-- someone you aren't looking at whispers to you. They never did, and it's the same line a real whisper makes
local function Speech(client)
	if !ix.config.Get("sanityFalseSpeech", true) then return false end

	local people = {}

	for _, other in ipairs(player.GetAll()) do
		if other != client and other:Alive() and other:GetCharacter() and !other:IsDormant() and !other:GetNoDraw()
		and other:GetPos():DistToSqr(client:GetPos()) < 300 * 300
		and getViewAngle(other:EyePos()) > getHalfFOV(client) * 0.7 then
			table.insert(people, other)
		end
	end

	local speaker = people[math.random(#people)]
	if !speaker then return false end

	ix.chat.Send(speaker, "w", L(randomPhrase("sanitySpeech", 8, 1)))

	return true
end

-- your own voice on your own radio, saying something you never said
local function Radio(client)
	if !ix.config.Get("sanityFalseSpeech", true) then return false end

	local class

	for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
		if item:GetData("enabled") then
			if item.uniqueID == "module_radio" and item:GetData("equip") then
				class = ix.chat.classes.module_radio
			elseif item.base == "base_radios" then
				class = ix.chat.classes.radio
			end
		end
	end

	if !class then return false end

	-- helix sets this around real messages, the radio chatbox needs it to know where it belongs
	CHAT_CLASS = class
		chat.AddText(class.GetColor and class:GetColor(client, "") or class.color, string.format(class.format, client:Name(), L(randomPhrase("sanityRadio", 6, 1))))
	CHAT_CLASS = nil

	return true
end

local doorClasses = {"prop_door_rotating", "func_door_rotating", "func_door"}

-- someone tries the handle of a door that you aren't looking at
local function Door(client)
	local doors = {}

	for _, class in ipairs(doorClasses) do
		for _, door in ipairs(ents.FindByClass(class)) do
			if !door:IsDormant() then
				local position = door:WorldSpaceCenter()
				local distance = position:DistToSqr(client:EyePos())

				if distance > 120 * 120 and distance < 900 * 900 and getViewAngle(position) > getHalfFOV(client) then
					table.insert(doors, position)
				end
			end
		end
	end

	local position = doors[math.random(#doors)]
	if !position then return false end

	-- slowly at first, then they want in
	local tries = math.random(2, 4)

	for i = 1, tries do
		timer.Simple(i * 0.9 - i * i * 0.08, function()
			playAt("handle", position, 68, 0.3 + i * 0.1, 85)
		end)
	end

	if math.random(3) == 1 then
		timer.Simple(tries * 0.9 + 1.5, function()
			playAt("latch", position, 66, 0.5, 75)
		end)
	end

	return true
end

-- looks exactly like the real ones
local function Notice()
	if !ix.config.Get("sanityWhispers", true) then return false end

	ix.util.Notify(L("sanityNotice" .. math.random(6)))

	return true
end

-- everyone at the edge of your view turns their head to you
local function Stare()
	if #player.GetAll() < 2 or stareEnd > CurTime() then return false end

	stareEnd = CurTime() + math.Rand(15, 40)

	return true
end

-- corpses lie a bit different every time you look away
local function Corpses(client)
	local half = getHalfFOV(client)

	for _, corpse in ipairs(ents.FindByClass("prop_ragdoll")) do
		local bone = corpse:LookupBone("ValveBiped.Bip01_Head1")

		if bone and corpse:GetPos():DistToSqr(client:GetPos()) < 700 * 700 and getViewAngle(corpse:GetPos()) > half + 15 then
			corpse:ManipulateBoneAngles(bone, Angle(math.random(-20, 20), math.random(-30, 30), math.random(-65, 65)))

			return true
		end
	end

	return false
end

-- the lights fail for a moment. In one of the dark gaps someone stands in front of you
local function LightsOut(client)
	if !ix.option.Get("sanityScreenEffects", true) then return false end

	if !ix.option.Get("sanityFlashes", true) then
		-- one slow dip instead
		blackout = {start = CurTime(), length = 3, bSlow = true}
		return true
	end

	-- never more than three a second
	blackout = {start = CurTime(), length = 1.9, cuts = {{0, 0.12}, {0.5, 0.62}, {1.05, 1.75}}}

	surface.PlaySound("eternalis/signalis_ui/light_switch_019.wav")

	timer.Simple(0.62, function()
		if !IsValid(client) or !client:Alive() then return end

		local spot = findSpot(client, 0, 0.25, 180, 420)

		if spot then
			-- only between the second and the last gap
			createFigure(client, spot, 1, {bStare = true, length = 0.43, fadeSpeed = 40})
		end
	end)

	return true
end

-- the flashlight struggles for a moment, only on your own screen
local function Lamp(client)
	if !client:GetNetVar("flashlightModule") or !ix.option.Get("sanityScreenEffects", true) then return false end

	lamp = {start = CurTime(), length = math.Rand(1.5, 3), seed = math.random(1000)}

	return true
end

-- over the ceiling, from one side to the other
local function Crawl(client)
	local start = getBehind(client, 250, 450) + Vector(0, 0, 90)
	local toOther = (client:EyePos() + Vector(0, 0, 90) - start) * 1.6

	for i = 0, 7 do
		timer.Simple(i * 0.32 + math.Rand(0, 0.12), function()
			playAt("knock", start + toOther * (i / 7), 68, 0.35, math.random(50, 62))
		end)
	end

	return true
end

-- something heavy gets dragged towards you, and stops
local function Drag(client)
	local start = getBehind(client, 600, 1000)

	for i = 0, 5 do
		timer.Simple(i * 1.7, function()
			if IsValid(client) then
				playAt("chain", LerpVector(i / 7, start, client:GetPos()), 72, 0.3 + i * 0.09, 62)
			end
		end)
	end

	return true
end

-- someone runs up behind you. Nobody's there
local function Chase(client)
	for i = 0, 9 do
		timer.Simple(i * 0.21, function()
			if !IsValid(client) then return end

			local back = Angle(0, client:EyeAngles().y, 0):Forward() * -(700 - i * 70)
			playAt("step", client:GetPos() + back, 72, 0.4 + i * 0.05, 95)
		end)
	end

	timer.Simple(2.3, function()
		if IsValid(client) and client:Alive() then
			playAt("breath", getBehind(client, 30, 50), 60, 0.6, 85)
		end
	end)

	return true
end

-- a body, and it's yours
local function Twin(client)
	local spot, darkness = findSpot(client, 0.5, 0.9, 140, 600)
	if !spot then return false end

	playAt("sob", spot, 66, 0.35, 85)

	return createFigure(client, spot, darkness, {
		poses = {"zombie_slump_idle_01", "zombie_slump_idle_02", "idle_all_cower"},
		path = client:GetModel(),
		skin = client:GetSkin(),
		length = 14
	})
end

-- something hits you from behind, it doesn't hurt
local function Hit(client)
	playAt("hit", client:GetPos() + Vector(0, 0, 50) - client:EyeAngles():Forward() * 30, 70, 0.7, 90)

	if ix.option.Get("sanityScreenEffects", true) then
		util.ScreenShake(client:GetPos(), 5, 6, 0.5, 100)
	end

	return true
end

local function Growl()
	playInHead("growl", 0.45, 3)

	return true
end

-- your heart stops for a moment
local function Flatline()
	playInHead("flatline", 0.3, 5)

	return true
end

-- all of them, everywhere it's dark
local function Crowd(client)
	removeFigures()

	for i = 1, 7 do
		local spot, darkness = findSpot(client, 0.5, 1.3, 180, 900)
		local bFree = spot != nil

		for _, figure in ipairs(figures) do
			if spot and figure.model:GetPos():DistToSqr(spot) < 50 * 50 then
				bFree = false
			end
		end

		if bFree then
			createFigure(client, spot, darkness, {bCrowd = true, length = math.Rand(8, 12), fadeSpeed = 0.4})
		end
	end

	if #figures == 0 then return false end

	playInHead("god", 0.5, 9, 88)
	PLUGIN:ShowBigText()

	return true
end

-- it runs at you, and is gone right before it gets you
local function Rush(client)
	local spot = findSpot(client, 0, 0.6, 420, 1200, true)
	if !spot then return false end

	local figure = createFigure(client, spot, 1, {
		bRush = true, bStare = true, speed = 420, velocity = Vector(0, 0, 0), length = 4, fadeSpeed = 4,
		path = stalker and stalker.path, skin = stalker and stalker.skin
	})
	if !figure then return false end

	figure.model:SetPoseParameter("move_x", 1)
	figure.eyes = true

	for i = 0, 7 do
		timer.Simple(i * 0.2, function()
			if IsValid(figure.model) then
				playAt("step", figure.model:GetPos(), 74, 0.6, 78)
			end
		end)
	end

	return true
end

-- in front of you when there's enough space, otherwise from behind. There's always some place it can come from
local function findTackleSpot(client)
	local half = getHalfFOV(client)
	local spot = findSpot(client, 0, 0.6, 450, 1150, true)
		or findSpot(client, 130 / half, 180 / half, 200, 1150, true)
		or findSpot(client, 0, 180 / half, 100, 1150, true)

	if spot then return spot end

	local back = Angle(0, client:EyeAngles().y, 0):Forward() * -80

	return client:GetPos() + back
end

local tackleEnd = 0

local function Tackle(client, length)
	length = length or 3.5
	tackleEnd = CurTime() + length + 0.5

	if !ix.option.Get("sanityPeripheral", true) then return false end

	local spot = findTackleSpot(client)
	local figure = createFigure(client, spot, 1, {
		tackle = {contact = CurTime() + length - TACKLE_FALL, nextStep = 0},
		path = stalker and stalker.path, skin = stalker and stalker.skin
	})
	if !figure then return false end

	playSequence(figure.model, {"idle_all_01", "idle_all_02"})
	figure.eyes = true
	eyes, shade = nil, nil

	-- so you know where to look
	playAt("breath", spot + HEAD, 76, 0.9, 66)

	return true
end

net.Receive("ixSanityTackle", function()
	local length = net.ReadFloat()
	local client = LocalPlayer()

	if IsValid(client) and client:Alive() then
		Tackle(client, length)
	end
end)

function PLUGIN:IsTackled()
	return tackleEnd > CurTime()
end

function PLUGIN:StopTackle()
	tackleEnd = 0
	removeFigures()
end

-- turns your head to it, then you go down. Changed in place like the view sway does, so other hooks still run
hook.Add("CalcView", "ixPeripheralTackle", function(client, origin, angles)
	local figure = figures[1]

	if !figure or !figure.tackle or !IsValid(figure.model) or !ix.option.Get("sanityScreenEffects", true)
	or client:GetViewEntity() != client or client:ShouldDrawLocalPlayer() then
		return
	end

	local passed = CurTime() - figure.tackle.contact
	local turn = math.Clamp(passed / TACKLE_TURN + 1, 0, 1)
	if turn <= 0 then return end

	local wanted = (figure.model:GetPos() + HEAD - origin):Angle()
	angles:Set(LerpAngle(math.ease.InOutQuad(turn), angles, wanted))

	local fall = math.Clamp(passed / TACKLE_FALL, 0, 1) ^ 2

	angles.p = angles.p - fall * 35
	angles.r = angles.r + fall * 25
	origin.z = origin.z - fall * client:GetViewOffset().z * 0.35
end)

-- a second is missing. Never in a fight
local function Lapse(client)
	if !ix.option.Get("sanityScreenEffects", true) or client:IsWepRaised() or client:InVehicle() then return false end

	lapseEnd = CurTime() + 0.9
	surface.PlaySound("eternalis/ui/sudden_impact_short_bass.wav")

	return true
end

-- stage: when it starts to happen, see cl_buildup.lua
local events = {
	watcher = {run = Watcher, stage = 1, bFigure = true},
	eyes = {run = Eyes, stage = 1, bFigure = true},
	knock = {run = Knock, stage = 1},
	far = {run = Far, stage = 1},
	passer = {run = Passer, stage = 1, bFigure = true},
	steps = {run = Steps, stage = 1},
	sob = {run = Sob, stage = 1},

	peeker = {run = Peeker, stage = 2, bFigure = true},
	shade = {run = Shade, stage = 2, bFigure = true},
	creature = {run = Creature, stage = 2},
	door = {run = Door, stage = 2},
	lamp = {run = Lamp, stage = 2},

	stalker = {run = Stalker, stage = 3, bFigure = true},
	crosser = {run = Crosser, stage = 3, bFigure = true},
	body = {run = Body, stage = 3, bFigure = true},
	echo = {run = Echo, stage = 3},
	drag = {run = Drag, stage = 3},
	crawl = {run = Crawl, stage = 3},
	corpses = {run = Corpses, stage = 3},
	stare = {run = Stare, stage = 3, bFigure = true},

	whisper = {run = Whisper, stage = 4},
	speech = {run = Speech, stage = 4},
	radio = {run = Radio, stage = 4},
	notice = {run = Notice, stage = 4},
	breath = {run = Breath, stage = 4},
	voices = {run = Voices, stage = 4},
	chase = {run = Chase, stage = 4},
	hit = {run = Hit, stage = 4},
	rush = {run = Rush, stage = 4, bFigure = true, bJumpscare = true},
	twin = {run = Twin, stage = 4, bFigure = true},
	blackout = {run = LightsOut, stage = 4, bFigure = true},

	crowd = {run = Crowd, stage = 5, bFigure = true},
	growl = {run = Growl, stage = 5},
	flatline = {run = Flatline, stage = 5},
	lapse = {run = Lapse, stage = 5},

	-- never at random, the server starts it when they faint. Only here for ix_hallucinate
	tackle = {run = function(client) return Tackle(client) end, stage = 6}
}

local used = {} -- nothing repeats until everything else of its stage had its turn
local nextStalker

local function canRun(name, event)
	if event.bJumpscare and !LocalPlayer():CanBeJumpscared() then return false end

	return (!event.bFigure or ix.option.Get("sanityPeripheral", true) and #figures == 0) and !used[name]
end

-- everything of one stage that didn't happen yet, in a random order
local function runFromStage(client, stage)
	local possible = {}

	for name, event in pairs(events) do
		if event.stage == stage and name != "stalker" and canRun(name, event) then
			table.insert(possible, math.random(#possible + 1), name)
		end
	end

	-- not all of them work everywhere
	for _, name in ipairs(possible) do
		if events[name].run(client) then
			used[name] = true
			return true
		end
	end

	-- had them all, so they can come back later
	for name, event in pairs(events) do
		if event.stage == stage then
			used[name] = nil
		end
	end

	return false
end

local function runNextEvent(client, stage)
	-- mostly the worst that can happen, with an older one in between
	if stage > 1 and math.random(3) == 1 then
		stage = math.random(stage - 1)
	end

	for i = stage, 1, -1 do
		if runFromStage(client, i) then return end
	end
end

-- the one who follows you has its own clock, so it always comes back. More often the worse it gets
local function updateStalker(client, pressure, stage)
	if stage < 2 then
		nextStalker = nil
	elseif !nextStalker then
		nextStalker = CurTime() + 8
	elseif nextStalker < CurTime() then
		local bShown = canRun("stalker", events.stalker) and Stalker(client)

		-- keeps trying until there's a place for it
		nextStalker = CurTime() + (bShown and Lerp(pressure, 55, 14) * math.Rand(0.85, 1.15) or 3)
	end
end

local nextEvent
local bTracked = false

timer.Create("ixPeripheral", 1, 0, function()
	local client = LocalPlayer()
	if !IsValid(client) or !client.GetCharacter then return end

	-- the sanity system is disabled, or only for this character. Sane people still feel the dread, they don't
	if !client:GetSanity() then
		if bTracked then
			bTracked = false
			PLUGIN:CharacterLoaded()
		end

		return
	end

	bTracked = true
	updateMadness(client)

	-- it loses you when you get better
	if madness < 0.15 then
		stalker = nil
	end

	local bWorse = PLUGIN:UpdatePressure(madness)
	local pressure, stage = PLUGIN:GetPressure()

	if stage == 0 or PLUGIN:IsFainted() or PLUGIN:HasArrived() or !ix.config.Get("sanityHallucinations", true) then
		nextEvent, nextStalker = nil, nil
		return
	end

	updateStalker(client, pressure, stage)

	if bWorse or !nextEvent then
		-- every stage starts with something new
		nextEvent = CurTime() + 4
	elseif nextEvent < CurTime() then
		-- about every 85 seconds when it starts, every 7 at the end
		nextEvent = CurTime() + Lerp(pressure, 90, 7) * math.Rand(0.85, 1.15)
		runNextEvent(client, stage)
	end
end)

-- to try them out: ix_hallucinate watcher, or ix_hallucinate pressure 0.6 to skip ahead
concommand.Add("ix_hallucinate", function(client, _, arguments)
	if !client:IsAdmin() then return end

	if arguments[1] == "pressure" then
		PLUGIN:SetPressure(math.Clamp(tonumber(arguments[2]) or 0, 0, 1))
		return
	end

	local event = events[arguments[1]]

	if event then
		print(event.run(client) and "Look away." or "There's no good place for it here, or it's already happening.")
	else
		local pressure, stage = PLUGIN:GetPressure()

		print("pressure: " .. math.Round(pressure, 2) .. " (stage " .. stage .. "), madness: " .. math.Round(madness, 2) .. ", dread: " .. math.Round(dread, 2))
		print("events: " .. table.concat(table.GetKeys(events), ", "))
	end
end, function(command)
	local list = {}

	for name in SortedPairs(events) do
		table.insert(list, command .. " " .. name)
	end

	return list
end)

-- the steps behind you

local function updateEcho(client)
	for i = #echoSteps, 1, -1 do
		if echoSteps[i].time < CurTime() then
			playAt("step", echoSteps[i].position, 62, 0.3, math.random(82, 90))
			table.remove(echoSteps, i)
		end
	end

	if echoEnd < CurTime() or !client:Alive() then return end

	local velocity = client:GetVelocity()
	velocity.z = 0

	local speed = velocity:Length()
	local bMoving = speed > 50 and client:OnGround()

	if bMoving then
		echoDistance = echoDistance + speed * FrameTime()
		echoStopped = false
	end

	if echoDistance > STRIDE or !bMoving and !echoStopped then
		-- the last one comes late
		table.insert(echoSteps, {
			time = CurTime() + (bMoving and 0.24 or 0.65),
			position = client:GetPos() - client:EyeAngles():Forward() * 100
		})

		echoDistance = 0
		echoStopped = !bMoving
	end
end

hook.Add("Think", "ixPeripheralEcho", function()
	local client = LocalPlayer()

	if IsValid(client) and (echoEnd > CurTime() or #echoSteps > 0) then
		updateEcho(client)
	end
end)

-- the light you carry

-- how bright the flashlight module is, 1 is normal
function PLUGIN:GetLampScale()
	local scale = 1

	-- it gets weaker while the one who follows you is close
	local figure = figures[1]

	if figure and figure.bStalker and ix.option.Get("sanityScreenEffects", true) then
		scale = 1 - 0.45 * math.Clamp(figure.alpha / figure.maxAlpha, 0, 1)
	end

	if lamp then
		local time = CurTime() - lamp.start

		if time > lamp.length then
			lamp = nil
		elseif ix.option.Get("sanityFlashes", true) then
			-- five steps a second, so it's never a strobe light
			scale = scale * util.SharedRandom("ixSanityLamp", 0.15, 1, lamp.seed + math.floor(time * 5))
		else
			scale = scale * (1 - math.sin(time / lamp.length * math.pi) * 0.7)
		end
	end

	return scale
end

-- how far you can see around you without a flashlight, 1 is normal
function PLUGIN:GetNearLightScale()
	return ix.option.Get("sanityScreenEffects", true) and 1 - self:GetPressure() * 0.55 or 1
end

-- the staring crowd

hook.Add("PrePlayerDraw", "ixPeripheralStare", function(other)
	local client = LocalPlayer()
	if other == client then return end

	if stareEnd < CurTime() then
		if other.ixStaring then
			other:SetPoseParameter("head_yaw", 0)
			other.ixStaring = nil
		end

		return
	end

	-- looks away before you can be sure
	local bPeripheral = getViewAngle(other:EyePos()) > getHalfFOV(client) * 0.5
	local wanted = 0

	if bPeripheral then
		local yaw = (client:EyePos() - other:EyePos()):Angle().y

		wanted = math.Clamp(math.NormalizeAngle(yaw - other:EyeAngles().y), -75, 75)
	end

	other.ixStaring = math.Approach(other.ixStaring or 0, wanted, FrameTime() * (bPeripheral and 60 or 400))
	other:SetPoseParameter("head_yaw", other.ixStaring)
	other:InvalidateBoneCache()
end)

-- what's on the screen

local radial = Material("helix/gui/radial-gradient.png")
local vignette = Material("helix/gui/vignette.png")

local function drawBlob(x, y, w, h, alpha)
	surface.SetDrawColor(0, 0, 0, alpha)
	surface.DrawTexturedRect(x - w * 0.5, y - h * 0.5, w, h)
end

local function drawShade(client, w, h)
	local fraction = math.TimeFraction(shade.start, shade.start + shade.length, CurTime())

	-- turning towards it pushes it out of the screen
	local turned = math.NormalizeAngle(client:EyeAngles().y - shade.yaw) * shade.side
	local out = math.Clamp(turned / 14, 0, 1)

	if fraction >= 1 or out >= 1 or turned < -60 then
		shade = nil
		return
	end

	local alpha = math.sin(fraction * math.pi) * (1 - out) * (110 + madness * 90)
	local sway = math.sin(CurTime() * 0.9) * h * 0.006
	-- positive yaw is to the left
	local x = shade.side == 1 and -h * (0.02 + out * 0.2) or w + h * (0.02 + out * 0.2)
	local y = h * shade.y + sway

	-- a head and shoulders that lean into the picture
	surface.SetMaterial(radial)
	drawBlob(x + shade.side * h * 0.03, y, h * 0.2, h * 0.26, alpha)
	drawBlob(x, y + h * 0.3, h * 0.38, h * 0.5, alpha)
	drawBlob(x, y + h * 0.6, h * 0.42, h * 0.8, alpha)
end

local function getBlackoutAlpha()
	local time = CurTime() - blackout.start

	if time > blackout.length then
		blackout = nil
		return 0
	end

	if blackout.bSlow then
		return math.sin(time / blackout.length * math.pi) * 200
	end

	for _, cut in ipairs(blackout.cuts) do
		if time >= cut[1] and time < cut[2] then
			return 250
		end
	end

	return 0
end

hook.Add("HUDPaintBackground", "ixPeripheralScreen", function()
	local client = LocalPlayer()
	if !client:Alive() then return end

	local w, h = ScrW(), ScrH()

	local pressure = PLUGIN:GetPressure()

	if pressure > 0.3 and ix.option.Get("sanityScreenEffects", true) then
		-- the view gets narrower, slowly breathing
		local pulse = 0.85 + math.sin(CurTime() * 0.7) * 0.15

		surface.SetMaterial(vignette)
		surface.SetDrawColor(0, 0, 0, math.min((pressure - 0.3) * 330 * pulse + PLUGIN:GetThump() * 80, 255))
		surface.DrawTexturedRect(0, 0, w, h)
	end

	if shade then
		drawShade(client, w, h)
	end

	local dark = blackout and getBlackoutAlpha() or 0

	if lapseEnd > CurTime() then
		dark = 255
	end

	if dark > 0 then
		surface.SetDrawColor(0, 0, 0, dark)
		surface.DrawRect(0, 0, w, h)
	end
end)

-- the walls breathe. PLUGIN:RenderScreenspaceEffects is already used in cl_plugin.lua
hook.Add("RenderScreenspaceEffects", "ixPeripheralWarp", function()
	local pressure = PLUGIN:GetPressure()
	if pressure < 0.55 or !ix.option.Get("sanityScreenEffects", true) then return end

	local breath = math.max(math.sin(CurTime() * 0.45), 0)

	if breath > 0.05 then
		DrawMaterialOverlay("effects/water_warp01", (pressure - 0.55) * 0.05 * breath)
	end
end)

-- an item has something to say, for as long as you don't look again
function PLUGIN:PopulateItemTooltip(tooltip, item)
	if madness < 0.5 or !ix.config.Get("sanityHallucinations", true) then return end

	local seed = (item.id or 0) + math.floor(CurTime() / 25)
	if util.SharedRandom("ixSanityItem", 0, 1, seed) > madness * 0.15 then return end

	local row = tooltip:AddRow("sanity")
	row:SetText(L("sanityItem" .. math.floor(util.SharedRandom("ixSanityLine", 1, 5.99, seed))))
	row:SetTextColor(derma.GetColor("Error", tooltip))
	row:SizeToContents()
end

-- people aren't who they are. Stays the same for a while, so looking twice doesn't help
function PLUGIN:PopulateCharacterInfo(client, character, tooltip)
	if madness < 0.6 or !ix.config.Get("sanityHallucinations", true) then return end

	local seed = character:GetID() + math.floor(CurTime() / 40)
	if util.SharedRandom("ixSanityPerson", 0, 1, seed) > madness * 0.2 then return end

	local row = tooltip:AddRow("sanity")
	row:SetText(L("sanityPerson" .. math.floor(util.SharedRandom("ixSanityPersonLine", 1, 5.99, seed))))
	row:SetTextColor(derma.GetColor("Error", tooltip))
	row:SizeToContents()
end

-- nothing follows you into another character
function PLUGIN:CharacterLoaded()
	removeFigures()
	self:ResetBuildup()

	shade, blackout, eyes, stalker, lamp = nil, nil, nil, nil, nil
	echoEnd, stareEnd, lapseEnd = 0, 0, 0
	echoSteps = {}
	madness, dread = 0, 0
	nextEvent = nil
	used, nextStalker = {}, nil
	tackleEnd = 0
end
