local PLUGIN = PLUGIN

-- How far gone you are, the "pressure" from 0 to 1. Madness (see cl_peripheral.lua) decides how high it can get, but it takes
-- minutes to climb there. Everything gets more frequent, louder and closer with it, and each stage adds worse things.
-- At the very end is the breakdown from the server: when that's full, they faint.

-- 1 uneasy, 2 watched, 3 followed, 4 hunted, 5 breaking
PLUGIN.stages = {0.05, 0.25, 0.45, 0.65, 0.85}

local NPC = "eternalis/environment/npc/"
local UI = "eternalis/ui/"

-- always there, they only get louder. from: the pressure they start at, volume: how loud at the worst, length: in seconds
local layers = {
	{path = UI .. "vinyl_needle_noise.wav", from = 0.15, volume = 0.18, length = 15.2},
	{path = NPC .. "creature_breathing.wav", from = 0.4, volume = 0.22, length = 84.2},
	{path = NPC .. "ghost_speech.wav", from = 0.6, volume = 0.16, length = 11},
	{path = NPC .. "halucinations.wav", from = 0.8, volume = 0.22, length = 7.8},
	-- only a breakdown gets this far
	{path = "eternalis/player/death/flatline.wav", from = 0.92, volume = 0.2, length = 9}
}

local stageSounds = {
	UI .. "sudden_transition_short.wav", UI .. "sudden_transition_short.wav", UI .. "sudden_transition_long.wav",
	UI .. "sudden_impact_long_synth.wav", UI .. "long_transition.wav"
}

local HEART = "physics/body/body_medium_impact_soft1.wav"
local HEART_HARD = "physics/body/body_medium_impact_hard1.wav"
local HEART_FROM = 0.72 -- of the pressure
local HEART_BREAKDOWN = 0.5 -- of the breakdown. From here it only gets louder, until they faint

-- without a breakdown it stays at distant things, the rest comes in the second half of the breakdown and speeds up
local CALM_LIMIT = 0.6
local RAMP_FROM, RAMP_TO = 0.5, 0.93
local ARRIVED = 0.98 -- of the breakdown. Nothing new shows up anymore, only the thumping is left until they faint

local pressure, stage = 0, 0
local nextBeat = 0
local faint -- {start, finish, line}

local function isInstalled(path)
	return #PLUGIN.GetInstalledSounds({path}) > 0
end

function PLUGIN:GetPressure()
	return pressure, stage
end

function PLUGIN:IsFainted()
	return faint != nil
end

local function updateLayers(bActive)
	for _, layer in ipairs(layers) do
		local volume = bActive and math.Clamp((pressure - layer.from) / (1 - layer.from), 0, 1) * layer.volume or 0

		if volume <= 0 then
			if layer.sound then
				layer.sound:FadeOut(3)
				layer.sound = nil
			end
		elseif !layer.sound or layer.finish < CurTime() then
			if layer.bMissing == nil then
				layer.bMissing = !isInstalled(layer.path)
			end

			if !layer.bMissing then
				if layer.sound then
					layer.sound:Stop()
				end

				layer.sound = CreateSound(game.GetWorld(), layer.path)
				layer.sound:SetSoundLevel(0)
				layer.sound:PlayEx(volume, 100)
				layer.finish = CurTime() + layer.length - 0.5
			end
		else
			layer.sound:ChangeVolume(volume, 1)
		end
	end
end

local function getStage()
	for i = #PLUGIN.stages, 1, -1 do
		-- a stage ends a bit lower than it starts, so it doesn't go back and forth
		if pressure >= PLUGIN.stages[i] - (stage >= i and 0.03 or 0) then return i end
	end

	return 0
end

-- once a second. Returns true when it just got to a worse stage
function PLUGIN:UpdatePressure(madness)
	-- it's quiet while they are out, and it starts all over after that
	if faint then
		pressure, stage = 0, 0
		updateLayers(false)
		return false
	end

	local bEnabled = ix.config.Get("sanityHallucinations", true)
	local breakdown = LocalPlayer():GetLocalVar("breakdown", 0)

	local limit = CALM_LIMIT

	if !ix.config.Get("sanityFaint", true) then
		-- there's no breakdown to wait for
		limit = 1
	elseif breakdown > RAMP_FROM then
		limit = Lerp(math.min((breakdown - RAMP_FROM) / (RAMP_TO - RAMP_FROM), 1) ^ 2, CALM_LIMIT, 1)
	end

	local highest = madness < 0.06 and 0 or math.min(madness / 0.66, limit)

	-- half of the time until they faint is the slow part. Getting better is a lot faster
	local speed = 10 / ix.config.Get("sanityFaintTime", 5)
	local climb = pressure < CALM_LIMIT and 0.001 + madness * 0.0011 or 0.0035

	pressure = math.Approach(pressure, highest, highest > pressure and climb * speed or 0.02)

	local newStage = getStage()
	local bWorse = newStage > stage

	stage = newStage
	updateLayers(bEnabled and LocalPlayer():Alive())

	if bWorse and bEnabled then
		if isInstalled(stageSounds[stage]) then
			LocalPlayer():EmitSound(stageSounds[stage], 60, 85, 0.15 + stage * 0.07, CHAN_AUTO)
		end

		chat.AddText(Color(140, 125, 145), L("sanityStage" .. stage))
	end

	return bWorse
end

function PLUGIN:SetPressure(value)
	pressure = value
	stage = getStage()
end

-- the thumping. Always the same two beats, but they come from somewhere behind you: closer, faster and heavier with the pressure
local THUMP_FAR, THUMP_NEAR = 320, 35
local THUMP_TURN = 14 -- degrees per beat. You can turn towards it for a moment, then it's behind you again

local thumpYaw
local lastThump, thumpStrength = 0, 0
local heartBreakdown = 0

-- the breakdown only arrives in steps of 2%, this moves along with the real one so the thumping never jumps
local function updateHeartBreakdown(client)
	local value = client:GetLocalVar("breakdown", 0)
	local highest = math.min(value + 0.02, 1)
	local step = FrameTime() / (ix.config.Get("sanityFaintTime", 5) * 60)

	if heartBreakdown > highest then
		-- getting better is three times as fast, like on the server
		heartBreakdown = math.Approach(heartBreakdown, highest, step * 3)
	else
		heartBreakdown = math.max(math.Approach(heartBreakdown, highest, step), value)
	end
end

-- 0 to 1, how bad the thumping is. It's only at its worst at the moment they faint
local function getHeartFraction()
	local fromPressure = math.Clamp((pressure - HEART_FROM) / (1 - HEART_FROM), 0, 1)

	-- there's no breakdown to wait for
	if !ix.config.Get("sanityFaint", true) then return fromPressure end

	local fromBreakdown = math.Clamp((heartBreakdown - HEART_BREAKDOWN) / (1 - HEART_BREAKDOWN), 0, 1) ^ 1.5

	-- the pressure is at its highest a while before they faint, so it can't be allowed to get all the way
	return math.max(fromBreakdown, fromPressure * 0.6)
end

local function thump(client, fraction, pitch, volume)
	local position = client:EyePos() + Angle(0, thumpYaw, 0):Forward() * Lerp(fraction, THUMP_FAR, THUMP_NEAR) - Vector(0, 0, 40)

	sound.Play(HEART, position, 75, pitch, volume)

	-- it gets heavy enough to feel it
	if fraction > 0.4 then
		local weight = (fraction - 0.4) / 0.6

		sound.Play(HEART, position, 75, 32, volume * weight)

		if ix.option.Get("sanityScreenEffects", true) then
			util.ScreenShake(client:GetPos(), weight * 2, 12, 0.25, 100)
		end
	end

	-- a sound can't be louder than 1, so the end needs another one on top
	if fraction > 0.6 then
		sound.Play(HEART_HARD, position, 75, 40, volume * (fraction - 0.6) / 0.4)
	end
end

-- the last seconds before they faint, only the thumping goes on. Not when it's full and they can't, like in a vehicle
function PLUGIN:HasArrived()
	if self:IsTackled() then return true end

	local breakdown = LocalPlayer():GetLocalVar("breakdown", 0)

	return breakdown >= ARRIVED and breakdown < 1
end

-- 0 to 1, for the edge of the screen
function PLUGIN:GetThump()
	return thumpStrength * math.Clamp(1 - (CurTime() - lastThump) / 0.45, 0, 1)
end

hook.Add("Think", "ixBuildupHeart", function()
	local client = LocalPlayer()
	if !IsValid(client) or !client.GetLocalVar or faint then return end

	updateHeartBreakdown(client)

	if nextBeat > CurTime() or !client:Alive() or !ix.config.Get("sanityHallucinations", true) then return end

	local fraction = getHeartFraction()
	if fraction <= 0 then return end

	local volume = Lerp(fraction, 0.08, 1)
	local behind = client:EyeAngles().y + 180

	thumpYaw = math.ApproachAngle(thumpYaw or behind, behind, THUMP_TURN)
	nextBeat = CurTime() + Lerp(fraction, 1.5, 0.42)
	lastThump, thumpStrength = CurTime(), fraction

	thump(client, fraction, 55, volume)

	timer.Simple(0.17, function()
		if IsValid(client) and !faint then
			thump(client, fraction, 45, volume * 0.7)
		end
	end)
end)

-- the world slowly tilts. Changed in place like the view sway does, so other hooks still run
hook.Add("CalcView", "ixBuildupTilt", function(client, origin, angles)
	if pressure < 0.3 or !ix.option.Get("sanityScreenEffects", true) then return end

	angles.r = angles.r + math.sin(CurTime() * 0.35) * (pressure - 0.3) * 4
end)

-- fainting

local GOD = "eternalis/horror/GOD LOVES YOU.mp3"
local faintSound

local function stopFaint(fade)
	faint = nil

	if faintSound then
		faintSound:FadeOut(fade)
		faintSound = nil
	end
end

net.Receive("ixSanityFaint", function()
	faint = {start = CurTime(), finish = CurTime() + net.ReadFloat(), line = math.random(8), bSudden = PLUGIN:IsTackled()}
	pressure, stage = 0, 0
	heartBreakdown = 0
	updateLayers(false)
	PLUGIN:StopTackle()

	if isInstalled(UI .. "sudden_impact_muffled.wav") then
		surface.PlaySound(UI .. "sudden_impact_muffled.wav")
	end

	-- at half the speed it lasts for 20 seconds
	if isInstalled(GOD) then
		faintSound = CreateSound(LocalPlayer(), GOD)
		faintSound:PlayEx(0.4, 50)
	end

	-- the blood on the walls was never there. Once it's dark, so they don't see it vanish
	-- there's no way to only remove some decals, so real blood and bullet holes go too, but only for them
	timer.Simple(1.5, function()
		RunConsoleCommand("r_cleardecals")
	end)
end)

local FADE_IN, FADE_OUT = 0.6, 6
local LINE_DELAY = 4.5

hook.Add("HUDPaintBackground", "ixBuildupFaint", function()
	if !faint then return end

	local time = CurTime()

	if time > faint.finish or !LocalPlayer():Alive() then
		stopFaint(1)
		return
	end

	-- the last seconds are for coming back. After the tackle it's dark at once, so the view doesn't jump back up
	local dark = math.min(faint.bSudden and 1 or (time - faint.start) / FADE_IN, (faint.finish - time) / FADE_OUT, 1)
	local w, h = ScrW(), ScrH()

	surface.SetDrawColor(0, 0, 0, 255 * dark)
	surface.DrawRect(0, 0, w, h)

	-- a different line every few seconds, only for a moment
	local passed = time - faint.start - 3

	if passed > 0 and time < faint.finish - FADE_OUT then
		local bFlash = ix.option.Get("sanityFlashes", true)
		local fraction = passed % LINE_DELAY / (bFlash and 0.25 or 1.5)

		if fraction < 1 then
			local line = (faint.line + math.floor(passed / LINE_DELAY)) % PLUGIN:GetPhraseCount(5, 3) + 1

			PLUGIN:DrawMemoryText(L(PLUGIN:GetPhrase("sanityDream", line, 5)), Color(200, 30, 30, bFlash and 230 or math.sin(fraction * math.pi) * 200))
		end
	end
end)

-- called by cl_peripheral.lua, nothing follows you into another character
function PLUGIN:ResetBuildup()
	pressure, stage = 0, 0
	heartBreakdown = 0
	stopFaint(0.5)
	updateLayers(false)
end
