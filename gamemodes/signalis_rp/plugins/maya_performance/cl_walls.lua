local PLUGIN = PLUGIN

-- closer things are always drawn, there you would notice when something shows up late
local NEAR_DISTANCE = 300
-- a wall this close to the thing itself doesn't count, doors sit inside of them
local TOLERANCE = 16
-- looks a bit ahead while moving, so things are already there when you come around the corner
local LOOK_AHEAD = 0.3

local pass = 0
local aheadPos

local result = {}
local trace = {mask = CONTENTS_SOLID, output = result}

-- [texture] = bool, glass and fences are textures too
local seeThrough = {}

local function isSeeThrough(texture)
	if (seeThrough[texture] == nil) then
		-- a model that belongs to the map, its collisions can be much bigger than how it looks
		local bSeeThrough = texture == "**studio**"

		if (!bSeeThrough and texture:sub(1, 2) != "**") then
			local material = Material(texture)

			bSeeThrough = texture:lower():find("toolsinvisible", 1, true) != nil or (material:GetInt("$translucent") or 0) != 0
				or (material:GetInt("$alphatest") or 0) != 0
		end

		seeThrough[texture] = bSeeThrough
	end

	return seeThrough[texture]
end

local function isBlocked(entity, from, to)
	trace.start = from
	trace.endpos = to
	trace.filter = LocalPlayer()

	util.TraceLine(trace)
	PLUGIN.wallTraces = PLUGIN.wallTraces + 1

	if (!result.Hit or result.Entity == entity) then return false end
	-- only walls and doors, everything else is too small or has holes
	if (!result.HitWorld and !(IsValid(result.Entity) and result.Entity:GetClass() == "func_door")) then return false end
	if (isSeeThrough(result.HitTexture)) then return false end

	return result.HitPos:DistToSqr(to) > TOLERANCE * TOLERANCE
end

-- the middle and the edges of its biggest side
local function getPoints(entity)
	local mins, maxs = entity:WorldSpaceAABB()
	local center = (mins + maxs) / 2
	local half = (maxs - mins) * 0.45

	local a, b

	if (half.x <= half.y and half.x <= half.z) then
		a, b = Vector(0, half.y, 0), Vector(0, 0, half.z)
	elseif (half.y <= half.z) then
		a, b = Vector(half.x, 0, 0), Vector(0, 0, half.z)
	else
		a, b = Vector(half.x, 0, 0), Vector(0, half.y, 0)
	end

	return {center, center + a + b, center - a + b, center + a - b, center - a - b, center + a, center - a}
end

local function checkWalls(entity, eyePos)
	local mins, maxs = entity:WorldSpaceAABB()
	local near = NEAR_DISTANCE + mins:Distance(maxs) / 2

	if (((mins + maxs) / 2):DistToSqr(eyePos) < near * near) then return false end

	for _, point in ipairs(getPoints(entity)) do
		if (!isBlocked(entity, eyePos, point) or (aheadPos and !isBlocked(entity, aheadPos, point))) then
			return false
		end
	end

	return true
end

-- every entity is only checked once per pass, things that are attached to it use the same result
function PLUGIN:StartWallPass()
	pass = pass + 1
	aheadPos = nil

	local client = LocalPlayer()
	if (!IsValid(client) or client:GetViewEntity() != client) then return end

	local velocity = client:GetVelocity()
	if (velocity:LengthSqr() < 50 * 50) then return end

	local eyePos = client:EyePos()

	aheadPos = util.TraceLine({
		start = eyePos,
		endpos = eyePos + velocity * LOOK_AHEAD,
		filter = client,
		mask = MASK_SOLID
	}).HitPos
end

function PLUGIN:IsBehindWall(entity, eyePos)
	if (!ix.option.Get("performanceWalls", true)) then
		entity.ixBehindWall = nil

		return false
	end

	if (entity.ixWallPass != pass) then
		entity.ixWallPass = pass
		entity.ixBehindWall = checkWalls(entity, eyePos)
	end

	return entity.ixBehindWall
end
