local PLUGIN = PLUGIN

-- The lights of a map are baked into it and don't exist on the client, so they're read from the map file.

local LUMP_MAGIC = "LZMA"

-- lights this close to each other are the same lamp
local MERGE_DISTANCE = 64
-- how far a lamp can be from the ceiling or wall it hangs on
local FIXTURE_DISTANCE = 24

local MAX_DISTANCE = 800
local MAX_NEARBY = 32

local DIRECTIONS = {
	Vector(0, 0, 1), Vector(1, 0, 0), Vector(-1, 0, 0),
	Vector(0, 1, 0), Vector(0, -1, 0), Vector(0, 0, -1)
}

PLUGIN.nearbyLamps = PLUGIN.nearbyLamps or {}

local function readEntities()
	local map = file.Open("maps/" .. game.GetMap() .. ".bsp", "rb", "GAME")
	if !map then return "" end

	-- "VBSP" and the version, then where the first lump is, which is the one with the entities
	map:Seek(8)
	local offset, length = map:ReadLong(), map:ReadLong()

	map:Seek(offset)
	local data = map:Read(length) or ""
	map:Close()

	-- some maps are compressed, with a different header than util.Decompress wants
	if data:sub(1, 4) == LUMP_MAGIC then
		data = util.Decompress(data:sub(13, 17) .. data:sub(5, 8) .. "\0\0\0\0" .. data:sub(18)) or ""
	end

	return data
end

local function readVector(text)
	local x, y, z = (text or ""):match("(%S+) (%S+) (%S+)")

	return Vector(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0)
end

local function getCell(position)
	return math.floor(position.x / MERGE_DISTANCE), math.floor(position.y / MERGE_DISTANCE), math.floor(position.z / MERGE_DISTANCE)
end

local function addToGrid(grid, entry)
	local x, y, z = getCell(entry.pos)
	local key = x .. " " .. y .. " " .. z

	grid[key] = grid[key] or {}
	table.insert(grid[key], entry)
end

local function findInGrid(grid, position, name)
	local x, y, z = getCell(position)

	for i = x - 1, x + 1 do
		for j = y - 1, y + 1 do
			for k = z - 1, z + 1 do
				for _, entry in ipairs(grid[i .. " " .. j .. " " .. k] or {}) do
					if entry.name == name and entry.pos:DistToSqr(position) <= MERGE_DISTANCE * MERGE_DISTANCE then
						return entry
					end
				end
			end
		end
	end
end

local function createLamp(keys, bSpot)
	local r, g, b, power = (keys._light or ""):match("(%S+) (%S+) (%S+) ?(%S*)")
	r, g, b, power = tonumber(r), tonumber(g), tonumber(b), tonumber(power) or 200

	if !r or !g or !b or power <= 0 or r + g + b <= 0 then return end

	-- the first styles and the ones with a pattern flicker, which can't be followed from here
	local style = tonumber(keys.style) or 0
	if (style > 0 and style < 32) or (keys.pattern or "") != "" then return end

	local reach = tonumber(keys._zero_percent_distance) or 0

	local lamp = {
		pos = readVector(keys.origin),
		name = keys.targetname or "",
		color = Color(math.Clamp(r, 0, 255), math.Clamp(g, 0, 255), math.Clamp(b, 0, 255)),
		reach = math.Clamp(reach > 0 and reach or math.sqrt(power) * 40, 200, 700),
		fov = 130
	}

	if bSpot then
		local angles = readVector(keys.angles)
		local pitch = tonumber(keys.pitch) or 0

		-- the pitch of a light is upside down, and is more important than the angles
		lamp.dir = Angle(pitch != 0 and -pitch or -angles.x, angles.y, 0):Forward()
		-- the cone is measured from the middle
		lamp.fov = math.Clamp((tonumber(keys._cone) or 45) * 2, 40, 150)
	end

	return lamp
end

function PLUGIN:LoadLamps()
	local spots, lights = {}, {}
	local lampGrid = {}

	for block in readEntities():gmatch("{(.-)}") do
		local class = block:match('"classname" "([^"]*)"')

		if class == "light" or class == "light_spot" then
			local keys = {}

			for key, value in block:gmatch('"([^"]*)" "([^"]*)"') do
				keys[key] = value
			end

			local bSpot = class == "light_spot"
			local lamp = createLamp(keys, bSpot)

			if lamp then
				table.insert(bSpot and spots or lights, lamp)
			end
		end
	end

	self.lamps = {}

	-- lamps are often made of a spot and a normal light. The spot knows where it's facing, so it goes first
	for _, list in ipairs({spots, lights}) do
		for _, lamp in ipairs(list) do
			if !findInGrid(lampGrid, lamp.pos, lamp.name) then
				addToGrid(lampGrid, lamp)
				self.lamps[#self.lamps + 1] = lamp
			end
		end
	end
end

-- Mappers also put lights in the middle of the air to make a room brighter. Only the ones that hang on something are lamps
local function isFixture(lamp)
	for _, direction in ipairs(lamp.dir and {-lamp.dir} or DIRECTIONS) do
		local trace = util.TraceLine({
			start = lamp.pos,
			endpos = lamp.pos + direction * FIXTURE_DISTANCE,
			mask = MASK_SOLID
		})

		if trace.Hit then
			lamp.dir = lamp.dir or -direction

			return true
		end
	end

	return false
end

function PLUGIN:IsLampOn(lamp)
	return !GetNetVar("darkLamps", {})[lamp.name]
end

function PLUGIN:IsEnabled()
	return ix.config.Get("graphicsEnabled", true) and ix.option.Get("graphicsEnabled", true)
end

-- the closest lamps first
function PLUGIN:UpdateNearbyLamps()
	local eyePos = MainEyePos()
	local nearby = {}

	for _, lamp in ipairs(self.lamps) do
		local distance = lamp.pos:DistToSqr(eyePos)

		if distance < MAX_DISTANCE * MAX_DISTANCE then
			-- checked here and not when loading, so it's never thousands of traces at once
			if lamp.bFixture == nil then
				lamp.bFixture = isFixture(lamp)
			end

			if lamp.bFixture and self:IsLampOn(lamp) then
				lamp.distance = math.sqrt(distance)
				nearby[#nearby + 1] = lamp
			end
		end
	end

	table.sort(nearby, function(a, b)
		return a.distance < b.distance
	end)

	for i = #nearby, MAX_NEARBY + 1, -1 do
		nearby[i] = nil
	end

	self.nearbyLamps = nearby
end

function PLUGIN:InitPostEntity()
	self:LoadLamps()
end

concommand.Add("ix_graphics_debug", function()
	local fixtures, unchecked = 0, 0

	for _, lamp in ipairs(PLUGIN.lamps or {}) do
		if lamp.bFixture then
			fixtures = fixtures + 1
		elseif lamp.bFixture == nil then
			unchecked = unchecked + 1
		end
	end

	print("Lamps on the map:", #(PLUGIN.lamps or {}))
	print("Hanging on something:", fixtures, "not checked yet:", unchecked)
	print("Close and turned on:", #PLUGIN.nearbyLamps)
	print("Casting shadows:", table.Count(PLUGIN.shadowLamps))
	print("Names that are turned off:", table.concat(table.GetKeys(GetNetVar("darkLamps", {})), ", "))
end)
