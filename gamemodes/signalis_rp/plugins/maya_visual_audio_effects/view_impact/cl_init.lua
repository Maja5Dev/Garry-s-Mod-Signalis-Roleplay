
ix.option.Add("viewImpactEnabled", ix.type.bool, true, {
	category = "Visual Effects"
})

ix.option.Add("viewImpactIntensity", ix.type.number, 1, {
	category = "Visual Effects", min = 0.1, max = 3, decimals = 1
})

-- how much is left when the weapon is raised, so aiming doesn't suffer
local RAISED_SCALE = 0.5

-- the view hangs on a spring, impacts push it and it wobbles back
local STIFFNESS = 120
local DAMPING = 14
local KICK = 23 -- turns "how far should it go" into spring speed, depends on the two above
local MAX_STEP = 1 / 120

-- how much speed has to be lost at once, and when the impact is at its strongest
local WALL_MIN, WALL_MAX = 80, 320
local CEILING_MIN, CEILING_MAX = 60, 250
local LAND_MIN, LAND_MAX = 120, 600

local WALL_DISTANCE = 8
local WALL_COOLDOWN = 0.3

local offset, offsetSpeed = Vector(), Vector() -- in world space
local tilt, tiltSpeed = Vector(), Vector() -- pitch, yaw, roll

local lastVelocity
local bLastGrounded = true
local nextBump = 0
local lastFrame = 0

local function IsImpactEnabled(client)
	return ix.config.Get("viewImpactEnabled", true) and ix.option.Get("viewImpactEnabled", true)
		and client:Alive() and client:GetViewEntity() == client and !client:ShouldDrawLocalPlayer()
end

local function Reset()
	offset:Zero()
	offsetSpeed:Zero()
	tilt:Zero()
	tiltSpeed:Zero()

	lastVelocity = nil
end

local function Kick(client, move, pitch, yaw, roll)
	local scale = KICK * ix.option.Get("viewImpactIntensity", 1) * (client:IsWepRaised() and RAISED_SCALE or 1)

	offsetSpeed:Add(move * scale)
	tiltSpeed:Add(Vector(pitch, yaw, roll) * scale)
end

-- losing speed isn't enough, there has to be something in the way. Otherwise stopping would count too
local function TraceBody(client, direction, distance, lift)
	local mins, maxs

	if (client:Crouching()) then
		mins, maxs = client:GetHullDuck()
	else
		mins, maxs = client:GetHull()
	end

	local start = client:GetPos()

	return util.TraceHull({
		start = start,
		endpos = start + direction * distance,
		mins = Vector(mins.x, mins.y, mins.z + lift),
		maxs = maxs,
		filter = client,
		mask = MASK_PLAYERSOLID,
		collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
	})
end

local function CheckWall(client, velocity)
	local lost = lastVelocity - velocity
	lost.z = 0

	local speed = lost:Length()

	-- being pushed forward isn't running into something
	if (speed < WALL_MIN or lost:Dot(lastVelocity) <= 0) then return end

	local direction = lost:GetNormalized()
	-- lifted, so stairs and curbs don't count
	local trace = TraceBody(client, direction, WALL_DISTANCE, client:GetStepSize())

	if (!trace.Hit or trace.StartSolid or math.abs(trace.HitNormal.z) > 0.7) then return end

	nextBump = CurTime() + WALL_COOLDOWN

	local strength = math.Clamp(math.Remap(speed, WALL_MIN, WALL_MAX, 0.25, 1), 0, 1)
	local yaw = Angle(0, client:EyeAngles().y, 0)
	local forward = direction:Dot(yaw:Forward())
	local right = direction:Dot(yaw:Right())

	-- the body stops but the head keeps going
	Kick(client, direction * 2.5 * strength, forward * 4 * strength, -right * strength,
		(right * 4 + math.Rand(-1, 1)) * strength)
end

local function CheckCeiling(client, velocity)
	local lost = lastVelocity.z - velocity.z
	if (lastVelocity.z < CEILING_MIN or lost < CEILING_MIN) then return end

	if (!TraceBody(client, vector_up, 4, 0).Hit) then return end

	nextBump = CurTime() + WALL_COOLDOWN

	local strength = math.Clamp(math.Remap(lost, CEILING_MIN, CEILING_MAX, 0.3, 1), 0, 1)

	Kick(client, Vector(0, 0, -3 * strength), 3 * strength, 0, math.Rand(-1.5, 1.5) * strength)
end

local function CheckLanding(client)
	local speed = -lastVelocity.z
	if (speed < LAND_MIN) then return end

	local strength = math.Clamp(math.Remap(speed, LAND_MIN, LAND_MAX, 0.2, 1), 0, 1)

	Kick(client, Vector(0, 0, -8 * strength), 5 * strength, 0, math.Rand(-2, 2) * strength)
end

local function UpdateSpring(frameTime)
	-- small steps, so it feels the same at any framerate and never blows up
	local time = math.min(frameTime, 0.1)

	while (time > 0) do
		local step = math.min(time, MAX_STEP)
		time = time - step

		offsetSpeed:Add((offset * -STIFFNESS - offsetSpeed * DAMPING) * step)
		offset:Add(offsetSpeed * step)

		tiltSpeed:Add((tilt * -STIFFNESS - tiltSpeed * DAMPING) * step)
		tilt:Add(tiltSpeed * step)
	end
end

local function UpdateImpact(client)
	local bWalking = client:GetMoveType() == MOVETYPE_WALK and !client:InVehicle() and client:WaterLevel() < 2
	local bGrounded = client:OnGround()
	local velocity = client:GetVelocity()

	if (bWalking and lastVelocity) then
		if (CurTime() >= nextBump) then
			CheckWall(client, velocity)

			if (!bGrounded) then
				CheckCeiling(client, velocity)
			end
		end

		if (bGrounded and !bLastGrounded) then
			CheckLanding(client)
		elseif (!bGrounded and bLastGrounded and velocity.z > 100) then
			-- jumping
			Kick(client, Vector(0, 0, -1), 1, 0, 0)
		end
	end

	lastVelocity = bWalking and velocity or nil
	bLastGrounded = bGrounded

	UpdateSpring(FrameTime())

	-- keeps the camera out of walls and floors, even at the highest intensity
	offset.x = math.Clamp(offset.x, -5, 5)
	offset.y = math.Clamp(offset.y, -5, 5)
	offset.z = math.Clamp(offset.z, -14, 3)
end

local function ApplyImpact(origin, angles)
	origin:Add(offset)

	angles.p = angles.p + tilt.x
	angles.y = angles.y + tilt.y
	angles.r = angles.r + tilt.z
end

-- only the view, so it doesn't move your aim
-- changed in place like the view sway does, so other hooks still run
hook.Add("CalcView", "ixViewImpact", function(client, origin, angles)
	if (!IsImpactEnabled(client)) then
		Reset()
		return
	end

	-- can be called more than once per frame
	if (lastFrame != FrameNumber()) then
		lastFrame = FrameNumber()
		UpdateImpact(client)
	end

	ApplyImpact(origin, angles)
end)

-- move the weapon together with the view, otherwise it would slide around on the screen
hook.Add("CalcViewModelView", "ixViewImpact", function(weapon, viewModel, oldEyePos, oldEyeAngles, eyePos, eyeAngles)
	if (!IsImpactEnabled(LocalPlayer())) then return end

	ApplyImpact(eyePos, eyeAngles)
end)
