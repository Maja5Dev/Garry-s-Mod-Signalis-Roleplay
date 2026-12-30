local PLUGIN = PLUGIN

-- What being insane does to the camera: the colors shift, it drifts toward something while you stand still, stops listening for a moment, and
-- drags behind while the number stations from cl_transmission.lua play. The sway itself is in the view_sway effect.

local DRIFT_IDLE = 2 -- seconds without moving or touching the mouse
local DRIFT_DELAY = {3, 9} -- between two places to stare at
local DRIFT_HOLD = {4, 10} -- how long it keeps staring once it's there
local DRIFT_SIDE = {10, 35} -- how far to the side the place can be, in degrees
local DRIFT_PITCH = {-6, 9}
local DRIFT_SPEED = 4 -- degrees per second
local DRIFT_ACCELERATION = 2.5

local STUCK_DELAY = {45, 120}
local STUCK_LENGTH = {0.7, 1.1}

local LAG_CATCH_UP = 8 -- lower drags behind more
local LAG_LIMIT = 7 -- degrees
local LAG_RAISED = 0.35 -- how much is left with a raised weapon, so aiming still works

local SHIFT_DELAY = {15, 50}
local SHIFT_LENGTH = {5, 12}
local SHIFT_FADE = 2 -- seconds to fade in and out

-- add: tint of the whole screen, mul: how much that color is boosted, saturation: 1 is normal
local SHIFTS = {
	{add = {0.03, 0, 0}, mul = {0.5, 0, 0}, saturation = 0.8}, -- red
	{add = {0, 0.02, 0}, mul = {0.1, 0.4, 0}, saturation = 0.75}, -- sickly green
	{add = {0, 0.01, 0.03}, mul = {0, 0.1, 0.5}, saturation = 0.7}, -- cold
	{add = {0.02, 0, 0.025}, mul = {0.3, 0, 0.4}, saturation = 0.9}, -- purple
	{add = {0, 0, 0}, mul = {0, 0, 0}, saturation = 0.25} -- washed out
}

local plymeta = FindMetaTable("Player")

-- 0 = fully sane, 1 = no sanity left. Also used by the view sway and the filmgrain
function plymeta:GetInsanity()
	if !ix.option.Get("sanityScreenEffects", true) then return 0 end

	return 1 - math.Clamp((self:GetSanity() or PLUGIN.MAX_SANITY) / PLUGIN.MAX_SANITY, 0, 1)
end

function plymeta:IsCameraStuck()
	return (self.ixCameraStuck or 0) > CurTime()
end

local function isInsane(client)
	return client:Alive() and client:GetCharacter() and client:GetSanityLevel() == 1
		and ix.option.Get("sanityScreenEffects", true) and !PLUGIN:IsFainted()
end

-- the view belongs to something else in these
local function isBlocked(client)
	return client:InVehicle() or client:GetViewEntity() != client or client:ShouldDrawLocalPlayer()
		or client:GetMoveType() == MOVETYPE_NOCLIP
		or client:GetLocalVar("bIsHoldingObject", false)
		or IsValid(Entity(client:GetLocalVar("ragdoll", 0)))
end

-- drifting

local driftTarget, driftEnd
local driftSpeed = 0
local nextDrift = 0
local lastActive = 0
local lastMove = 0

-- the farthest of a few directions, so it's mostly down hallways and through doors
local function pickPlace(client)
	local start, angles = client:EyePos(), client:EyeAngles()
	local best, bestDistance = nil, 80

	for _ = 1, 6 do
		local side = math.Rand(DRIFT_SIDE[1], DRIFT_SIDE[2]) * (math.random(2) == 1 and 1 or -1)
		local direction = Angle(math.Rand(DRIFT_PITCH[1], DRIFT_PITCH[2]), angles.y + side, 0):Forward()

		local trace = util.TraceLine({
			start = start,
			endpos = start + direction * 3000,
			filter = client,
			mask = MASK_SOLID
		})

		local distance = trace.HitPos:Distance(start)

		if distance > bestDistance then
			best, bestDistance = trace.HitPos, distance
		end
	end

	return best
end

-- this turns the real aim, so others can see them stare at it too
hook.Add("CreateMove", "ixSanityDrift", function(cmd)
	local client = LocalPlayer()
	if !IsValid(client) or !client.GetSanityLevel then return end

	local time = SysTime()
	local delta = math.min(time - lastMove, 0.1)
	lastMove = time

	if cmd:GetMouseX() != 0 or cmd:GetMouseY() != 0 or cmd:GetButtons() != 0 or client:GetVelocity():Length() > 10
	or vgui.CursorVisible() or !isInsane(client) or isBlocked(client) or client:IsWepRaised() then
		lastActive = time
		driftTarget, driftSpeed = nil, 0
		return
	end

	if time - lastActive < DRIFT_IDLE or client:IsCameraStuck() then return end

	if !driftTarget then
		if time < nextDrift then return end

		driftTarget, driftEnd = pickPlace(client), nil
		nextDrift = time + math.Rand(DRIFT_DELAY[1], DRIFT_DELAY[2])

		if !driftTarget then return end
	end

	local angles = cmd:GetViewAngles()
	local wanted = (driftTarget - client:EyePos()):Angle()
	local pitch = math.NormalizeAngle(wanted.p - angles.p)
	local yaw = math.NormalizeAngle(wanted.y - angles.y)
	local distance = math.sqrt(pitch * pitch + yaw * yaw)

	if distance < 0.5 and !driftEnd then
		driftEnd = time + math.Rand(DRIFT_HOLD[1], DRIFT_HOLD[2])
	elseif driftEnd and driftEnd < time then
		driftTarget, driftSpeed = nil, 0
		nextDrift = time + math.Rand(DRIFT_DELAY[1], DRIFT_DELAY[2])
		return
	end

	-- starts and ends slowly
	driftSpeed = math.min(math.Approach(driftSpeed, DRIFT_SPEED, DRIFT_ACCELERATION * delta), distance * 0.8)
	if distance < 0.05 then return end

	local step = driftSpeed * delta / distance

	cmd:SetViewAngles(Angle(math.Clamp(angles.p + pitch * step, -89, 89), angles.y + yaw * step, angles.r))
end)

-- getting stuck

local nextStuck

-- the mouse does nothing for a moment. The view stays where it was, so nothing jumps when it works again
function PLUGIN:InputMouseApply(cmd, x, y, angles)
	local client = LocalPlayer()

	if client:IsCameraStuck() then
		return true
	end

	if !isInsane(client) then
		nextStuck = nil
	elseif !nextStuck then
		nextStuck = CurTime() + math.Rand(STUCK_DELAY[1], STUCK_DELAY[2])
	-- waits until they look around, they wouldn't notice it otherwise
	elseif nextStuck < CurTime() and (x != 0 or y != 0) and !isBlocked(client) then
		local length = math.Rand(STUCK_LENGTH[1], STUCK_LENGTH[2])

		client.ixCameraStuck = CurTime() + length
		nextStuck = CurTime() + length + math.Rand(STUCK_DELAY[1], STUCK_DELAY[2])

		return true
	end
end

-- lagging behind

local lagStrength = 0
local lagPitch, lagYaw = 0, 0
local lastAngles
local lastFrame = 0

local function updateLag(client)
	local frameTime = FrameTime()
	local angles = client:EyeAngles()
	local goal = 0

	if ix.option.Get("sanityScreenEffects", true) and client:Alive() and !isBlocked(client) then
		goal = PLUGIN:GetTransmissionStrength() * (client:IsWepRaised() and LAG_RAISED or 1)
	end

	lagStrength = math.Approach(lagStrength, goal, frameTime * 0.7)

	if lastAngles then
		local pitch = math.NormalizeAngle(angles.p - lastAngles.p)
		local yaw = math.NormalizeAngle(angles.y - lastAngles.y)

		-- anything faster than this was a teleport
		if math.abs(yaw) < 60 then
			lagPitch, lagYaw = lagPitch - pitch, lagYaw - yaw
		end
	end

	lastAngles = angles

	local left = math.exp(-LAG_CATCH_UP * frameTime)

	lagPitch = math.Clamp(lagPitch * left, -LAG_LIMIT, LAG_LIMIT)
	lagYaw = math.Clamp(lagYaw * left, -LAG_LIMIT, LAG_LIMIT)
end

local function applyLag(angles)
	angles.p = angles.p + lagPitch * lagStrength
	angles.y = angles.y + lagYaw * lagStrength
end

-- changed in place like the view sway does, so other hooks still run
hook.Add("CalcView", "ixSanityLag", function(client, origin, angles)
	-- can be called more than once per frame
	if lastFrame != FrameNumber() then
		lastFrame = FrameNumber()
		updateLag(client)
	end

	if lagStrength > 0 then
		applyLag(angles)
	end
end)

-- the weapon stays with the view
hook.Add("CalcViewModelView", "ixSanityLag", function(weapon, viewModel, oldEyePos, oldEyeAngles, eyePos, eyeAngles)
	if lagStrength > 0 then
		applyLag(eyeAngles)
	end
end)

-- shifting colors

local shift
local shiftEnd = 0
local shiftStrength = 0
local nextShift

local colorModify = {
	["$pp_colour_brightness"] = 0,
	["$pp_colour_contrast"] = 1
}

hook.Add("RenderScreenspaceEffects", "ixSanityColors", function()
	local client = LocalPlayer()
	if !IsValid(client) or !client.GetSanityLevel then return end

	local time = CurTime()

	if !isInsane(client) then
		nextShift, shiftEnd = nil, 0
	elseif !nextShift then
		nextShift = time + math.Rand(SHIFT_DELAY[1], SHIFT_DELAY[2])
	elseif nextShift < time and shiftStrength == 0 then
		shift = SHIFTS[math.random(#SHIFTS)]
		shiftEnd = time + math.Rand(SHIFT_LENGTH[1], SHIFT_LENGTH[2])
		nextShift = shiftEnd + math.Rand(SHIFT_DELAY[1], SHIFT_DELAY[2])
	end

	shiftStrength = math.Approach(shiftStrength, shift and shiftEnd > time and 1 or 0, FrameTime() / SHIFT_FADE)
	if shiftStrength == 0 then return end

	colorModify["$pp_colour_addr"] = shift.add[1] * shiftStrength
	colorModify["$pp_colour_addg"] = shift.add[2] * shiftStrength
	colorModify["$pp_colour_addb"] = shift.add[3] * shiftStrength
	colorModify["$pp_colour_mulr"] = shift.mul[1] * shiftStrength
	colorModify["$pp_colour_mulg"] = shift.mul[2] * shiftStrength
	colorModify["$pp_colour_mulb"] = shift.mul[3] * shiftStrength
	colorModify["$pp_colour_colour"] = Lerp(shiftStrength, 1, shift.saturation)

	DrawColorModify(colorModify)
end)
