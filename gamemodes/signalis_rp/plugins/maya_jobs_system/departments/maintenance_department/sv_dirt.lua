local PLUGIN = PLUGIN

util.AddNetworkString("ixDirtSpot")
util.AddNetworkString("ixDirtRemove")
util.AddNetworkString("ixDirtClear")

local SAMPLE_DELAY = 0.4
local CELL_SIZE = 96
local FORGET_DELAY = 600 -- places that are only walked through now and then never get dirty
local FORGET_SHARE = 0.9
local MERGE_DISTANCE = 56 -- dirt this close to a spot makes it worse instead of starting a new one
local SWEEP_DISTANCE = 48
local MIN_SIZE, MAX_SIZE = 40, 72

PLUGIN.dirt = PLUGIN.dirt or {}
PLUGIN.traffic = PLUGIN.traffic or {}
PLUGIN.nextDirtID = PLUGIN.nextDirtID or 1

local function WriteSpot(id, spot)
	net.WriteUInt(id, 16)
	net.WriteVector(spot.pos)
	net.WriteNormal(spot.normal)
	net.WriteUInt(spot.level, 2)
	net.WriteUInt(spot.size, 8)
end

function PLUGIN:SyncDirt(id, client)
	net.Start("ixDirtSpot")
		WriteSpot(id, self.dirt[id])

	if (client) then
		net.Send(client)
	else
		net.Broadcast()
	end
end

function PLUGIN:PlayerLoadedCharacter(client)
	net.Start("ixDirtClear")
	net.Send(client)

	for id in pairs(self.dirt) do
		self:SyncDirt(id, client)
	end

	-- The vignette belongs to the character's surroundings, so it's worked out again
	client.ixFacilityCold = nil
	client:SetLocalVar("facilityCold", false)
end

function PLUGIN:GetDirtShare()
	local maximum = ix.config.Get("maintenanceDirtMax")

	return maximum > 0 and math.min(1, table.Count(self.dirt) / maximum) or 0
end

function PLUGIN:AddDirt(position, normal, size, level)
	local id = self.nextDirtID

	self.nextDirtID = id % 65535 + 1
	self.dirt[id] = {pos = position, normal = normal, size = size, level = level or 1}
	self:SyncDirt(id)

	return id
end

function PLUGIN:SetDirtLevel(id, level)
	if (level > 0) then
		self.dirt[id].level = level
		self:SyncDirt(id)
		return
	end

	self.dirt[id] = nil

	net.Start("ixDirtRemove")
		net.WriteUInt(id, 16)
	net.Broadcast()
end

function PLUGIN:ClearDirt()
	self.dirt = {}
	self.traffic = {}

	net.Start("ixDirtClear")
	net.Broadcast()
end

function PLUGIN:FindDirt(position, distance)
	local closest, closestDistance = nil, distance * distance

	for id, spot in pairs(self.dirt) do
		local spotDistance = spot.pos:DistToSqr(position)

		if (spotDistance <= closestDistance) then
			closest, closestDistance = id, spotDistance
		end
	end

	return closest
end

local function TraceFloor(position)
	local trace = util.TraceLine({
		start = position + Vector(0, 0, 16),
		endpos = position - Vector(0, 0, 32),
		mask = MASK_SOLID_BRUSHONLY
	})

	if (trace.HitWorld and !trace.StartSolid and !trace.HitSky and trace.HitNormal.z > 0.9) then
		return trace
	end
end

-- Dirt is drawn flat, so it would stick out over stairs, ledges and into walls
local function IsFlat(trace, size)
	local radius = size * 0.4

	for _, offset in ipairs({Vector(radius, radius, 0), Vector(-radius, radius, 0), Vector(radius, -radius, 0),
		Vector(-radius, -radius, 0)}) do
		local corner = TraceFloor(trace.HitPos + offset)

		if (!corner or math.abs((corner.HitPos - trace.HitPos):Dot(trace.HitNormal)) > 1) then
			return false
		end
	end

	return true
end

-- Returns the ID of the spot that got dirtier, or nil if there is no room for dirt here.
function PLUGIN:MakeDirty(position)
	local id = self:FindDirt(position, MERGE_DISTANCE)

	if (id) then
		self:SetDirtLevel(id, math.min(self.dirt[id].level + 1, self.dirtLevels))
		return id
	end

	if (table.Count(self.dirt) >= ix.config.Get("maintenanceDirtMax")) then return end

	local size = math.random(MIN_SIZE, MAX_SIZE)
	local trace = TraceFloor(position + Vector(math.Rand(-16, 16), math.Rand(-16, 16), 0))

	if (trace and IsFlat(trace, size)) then
		return self:AddDirt(trace.HitPos, trace.HitNormal, size)
	end
end

-- Counts everyone who walks into a piece of floor. Standing around doesn't make it dirty.
function PLUGIN:AddTraffic(client)
	local position = client:GetPos()
	local key = string.format("%d %d %d", math.floor(position.x / CELL_SIZE), math.floor(position.y / CELL_SIZE),
		math.floor(position.z / CELL_SIZE + 0.5))

	if (client.ixDirtCell == key) then return end

	client.ixDirtCell = key
	self.traffic[key] = (self.traffic[key] or 0) + 1

	if (self.traffic[key] >= ix.config.Get("maintenanceDirtPasses") and self:IsInside(client)) then
		self.traffic[key] = 0
		self:MakeDirty(position)
	end
end

-- Takes one layer of dirt away. Returns whether there was any.
function PLUGIN:SweepDirt(position)
	local id = self:FindDirt(position, SWEEP_DISTANCE)

	if (!id) then
		return false
	end

	self:SetDirtLevel(id, self.dirt[id].level - 1)

	return true
end

timer.Create("ixMaintenanceTraffic", SAMPLE_DELAY, 0, function()
	if (!PLUGIN.bLoaded or !ix.config.Get("maintenanceDirtEnabled")) then return end

	for _, client in ipairs(player.GetAll()) do
		if (client:GetCharacter() and client:Alive() and client:GetMoveType() == MOVETYPE_WALK
		and client:GetGroundEntity() == game.GetWorld()) then
			PLUGIN:AddTraffic(client)
		end
	end
end)

timer.Create("ixMaintenanceForget", FORGET_DELAY, 0, function()
	for key, passes in pairs(PLUGIN.traffic) do
		PLUGIN.traffic[key] = passes >= 1 and passes * FORGET_SHARE or nil
	end
end)

function PLUGIN:GetDirtData()
	local data = {}

	for _, spot in pairs(self.dirt) do
		data[#data + 1] = {pos = spot.pos, normal = spot.normal, size = spot.size, level = spot.level}
	end

	return data
end

function PLUGIN:LoadDirtData(data)
	self:ClearDirt()

	for _, info in ipairs(data) do
		self:AddDirt(info.pos, info.normal, info.size, info.level)
	end
end
