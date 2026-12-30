
ix.option.Add("viewSwayEnabled", ix.type.bool, true, {
	category = "Visual Effects"
})

ix.option.Add("viewSwayIntensity", ix.type.number, 0.4, {
	category = "Visual Effects", min = 0.1, max = 3, decimals = 1
})

-- how much of the sway is left when the weapon is raised, so aiming doesn't suffer
local RAISED_SCALE = 0.4

-- how many times stronger it is with no sanity left. Standing still gets the most, walking already moves a lot
local INSANE_IDLE = 2.2
local INSANE_WALK = 1.25

local active = 0 -- fades everything out in the air, vehicles, noclip etc.
local move = 0 -- 0 = standing still, 1 = walking speed or faster
local run = 0 -- 0 = walking speed, 1 = running speed
local raised = 1
local insanity = 0 -- 0 = fully sane, 1 = no sanity left

local idleTime = 0
local stride = 0 -- one full circle is two steps
local lastFrame = 0

local swayRight, swayUp = 0, 0
local swayAngles = Angle()

local function IsSwayEnabled(client)
	return ix.config.Get("viewSwayEnabled", true) and ix.option.Get("viewSwayEnabled", true)
		and client:Alive() and client:GetViewEntity() == client and !client:ShouldDrawLocalPlayer()
end

local function UpdateSway(client)
	-- the insane lose control of the camera for a moment, see maya_sanity/cl_camera.lua
	if (client.IsCameraStuck and client:IsCameraStuck()) then return end

	local frameTime = FrameTime()
	local walkSpeed = math.max(ix.config.Get("walkSpeed", 130), 1)
	local runSpeed = ix.config.Get("runSpeed", 225)
	local speed = client:GetVelocity():Length2D()

	local bWalking = client:GetMoveType() == MOVETYPE_WALK and !client:InVehicle()
	local bGrounded = bWalking and client:OnGround()

	local moveGoal = bGrounded and math.Clamp(speed / walkSpeed, 0, 1) or 0
	local runGoal = bGrounded and math.Clamp((speed - walkSpeed) / math.max(runSpeed - walkSpeed, 1), 0, 1) or 0

	active = Lerp(frameTime * 5, active, bWalking and 1 or 0)
	move = Lerp(frameTime * 6, move, moveGoal)
	run = Lerp(frameTime * 4, run, runGoal)
	raised = Lerp(frameTime * 6, raised, client:IsWepRaised() and RAISED_SCALE or 1)

	-- sanity changes in steps, so fade to the new strength
	insanity = math.Approach(insanity, client.GetInsanity and client:GetInsanity() or 0, frameTime * 0.2)

	-- the speed only changes how fast these advance, so the sway never jumps
	idleTime = idleTime + frameTime
	stride = (stride + frameTime * Lerp(move, 3.5, 6) * Lerp(run, 1, 1.5)) % (math.pi * 2)

	local scale = active * raised * ix.option.Get("viewSwayIntensity", 1)
	local idle = scale * Lerp(move, 1, 0.3) * Lerp(insanity, 1, INSANE_IDLE)
	local walk = scale * move * Lerp(insanity, 1, INSANE_WALK)

	local side = math.sin(stride)
	local step = math.sin(stride * 2) -- the head dips once for every step

	swayRight = side * walk * Lerp(run, 0.12, 0.25)
	swayUp = step * walk * Lerp(run, 0.7, 1.5) + math.sin(idleTime * 0.9) * idle * 0.2

	-- idle speeds don't line up with each other, so the loop isn't noticeable
	swayAngles.p = step * walk * Lerp(run, 0.15, 0.35) + math.sin(idleTime * 0.9 + 0.6) * idle * 0.25
	swayAngles.y = math.cos(stride) * walk * Lerp(run, 0.05, 0.1) + math.sin(idleTime * 0.55) * idle * 0.15
	swayAngles.r = side * walk * Lerp(run, 0.15, 0.3) + math.sin(idleTime * 0.4) * idle * 0.25
end

local function ApplySway(origin, angles)
	origin:Add(angles:Right() * swayRight)
	origin.z = origin.z + swayUp

	angles:Add(swayAngles)
end

-- the view is changed in place without returning anything, so other hooks still get to run
hook.Add("CalcView", "ixViewSway", function(client, origin, angles)
	if (!IsSwayEnabled(client)) then return end

	-- can be called more than once per frame
	if (lastFrame != FrameNumber()) then
		lastFrame = FrameNumber()
		UpdateSway(client)
	end

	ApplySway(origin, angles)
end)

-- move the weapon together with the view, otherwise it would slide around on the screen
hook.Add("CalcViewModelView", "ixViewSway", function(weapon, viewModel, oldEyePos, oldEyeAngles, eyePos, eyeAngles)
	if (!IsSwayEnabled(LocalPlayer())) then return end

	ApplySway(eyePos, eyeAngles)
end)
