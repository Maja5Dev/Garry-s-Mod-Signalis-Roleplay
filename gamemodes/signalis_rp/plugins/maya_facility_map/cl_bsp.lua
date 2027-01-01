local PLUGIN = PLUGIN

-- Reads what the facility map needs out of the compiled map. Traces would also hit furniture and need a loaded world,
-- and the signs on the doors are only textures.

local LUMP_ENTITIES, LUMP_PLANES, LUMP_TEXDATA, LUMP_NODES, LUMP_TEXINFO, LUMP_FACES, LUMP_LEAFS = 0, 1, 2, 5, 6, 7, 10
local LUMP_MODELS, LUMP_LEAFBRUSHES, LUMP_BRUSHES, LUMP_BRUSHSIDES = 14, 17, 18, 19
local LUMP_STRINGS, LUMP_STRINGTABLE, LUMP_FACES_HDR = 43, 44, 58

local SOLID = 1 + 2 + 8 -- solid, window and grate
local SURF_SKY = 2 + 4

-- Brush entities that are a part of the building
local STATIC_CLASSES = {
	func_brush = true,
	func_wall = true,
	func_lod = true,
	func_reflective_glass = true,
	func_breakable = true,
	func_breakable_surf = true
}

local DOOR_CLASSES = {
	func_door = true,
	func_door_rotating = true,
	prop_door_rotating = true
}

local byte = string.byte

-- All of these take an offset that starts at 0
local function UShort(data, offset)
	local a, b = byte(data, offset + 1, offset + 2)

	return a + b * 256
end

local function Short(data, offset)
	local value = UShort(data, offset)

	return value >= 32768 and value - 65536 or value
end

local function Long(data, offset)
	local a, b, c, d = byte(data, offset + 1, offset + 4)
	local value = a + b * 256 + c * 65536 + d * 16777216

	return value >= 2147483648 and value - 4294967296 or value
end

local function Float(data, offset)
	local a, b, c, d = byte(data, offset + 1, offset + 4)
	local exponent = (d % 128) * 2 + math.floor(c / 128)

	if (exponent == 0) then return 0 end

	local value = (1 + ((c % 128) * 65536 + b * 256 + a) / 8388608) * 2 ^ (exponent - 127)

	return d >= 128 and -value or value
end

local function ReadLump(map, header, index)
	local entry = 8 + index * 16
	local length = Long(header, entry + 4)

	if (length <= 0) then return "", 0 end

	map:Seek(Long(header, entry))

	local data = map:Read(length)

	-- Compressed lumps have their own header, util.Decompress wants the one of normal LZMA files
	if (data:sub(1, 4) == "LZMA") then
		data = util.Decompress(data:sub(13, 17) .. data:sub(5, 8) .. "\0\0\0\0" .. data:sub(18)) or ""
	end

	return data, Long(header, entry + 8)
end

local function ParseVector(text)
	local x, y, z = (text or ""):match("(%S+)%s+(%S+)%s+(%S+)")

	return {tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0}
end

local function ParseEntities(data)
	local entities = {}

	for block in data:gmatch("{(.-)}") do
		local entity = {}

		for key, value in block:gmatch("\"([^\"]*)\"%s+\"([^\"]*)\"") do
			entity[key:lower()] = entity[key:lower()] or value
		end

		entities[#entities + 1] = entity
	end

	return entities
end

-- Something that changes when the map is compiled again
function PLUGIN:GetMapVersion()
	local map = file.Open("maps/" .. game.GetMap() .. ".bsp", "rb", "GAME")
	if (!map) then return end

	local version = util.CRC(map:Read(1036) .. map:Size())
	map:Close()

	return version
end

-- Returns the brushes of the building, the doors with the signs on them, and points that are inside of the map
function PLUGIN:ReadMap(pause)
	local map = file.Open("maps/" .. game.GetMap() .. ".bsp", "rb", "GAME")
	if (!map) then return end

	local header = map:Read(1036)
	local lumps, versions = {}, {}

	for _, index in ipairs({
		LUMP_ENTITIES, LUMP_PLANES, LUMP_TEXDATA, LUMP_NODES, LUMP_TEXINFO, LUMP_FACES, LUMP_LEAFS, LUMP_MODELS,
		LUMP_LEAFBRUSHES, LUMP_BRUSHES, LUMP_BRUSHSIDES, LUMP_STRINGS, LUMP_STRINGTABLE, LUMP_FACES_HDR
	}) do
		lumps[index], versions[index] = ReadLump(map, header, index)
		pause()
	end

	map:Close()

	local planes, nodes, leafs, models = lumps[LUMP_PLANES], lumps[LUMP_NODES], lumps[LUMP_LEAFS], lumps[LUMP_MODELS]
	local brushes, sides, texinfo = lumps[LUMP_BRUSHES], lumps[LUMP_BRUSHSIDES], lumps[LUMP_TEXINFO]
	local leafSize = versions[LUMP_LEAFS] == 0 and 56 or 32
	local faces = #lumps[LUMP_FACES] > 0 and lumps[LUMP_FACES] or lumps[LUMP_FACES_HDR]

	if (#models == 0 or #brushes == 0) then return end

	local function ReadPlane(index)
		local offset = index * 20

		return Float(planes, offset), Float(planes, offset + 4), Float(planes, offset + 8), Float(planes, offset + 12)
	end

	local result = {brushes = {}, doors = {}, seeds = {}}
	local added = {}

	local function AddBrush(index, origin)
		local offset = index * 12
		local contents = Long(brushes, offset + 8)

		if (bit.band(contents, SOLID) == 0) then return end

		local brush = {mins = {-65536, -65536, -65536}, maxs = {65536, 65536, 65536}, planes = {}}
		local first = Long(brushes, offset)

		for i = first, first + Long(brushes, offset + 4) - 1 do
			local x, y, z, distance = ReadPlane(UShort(sides, i * 8))
			local info = Short(sides, i * 8 + 2)

			distance = distance + x * origin[1] + y * origin[2] + z * origin[3]

			if (info >= 0 and bit.band(Long(texinfo, info * 72 + 64), SURF_SKY) != 0) then
				brush.bSky = true
			end

			-- straight sides only need the box, which is most of them
			if (x > 0.999) then
				brush.maxs[1] = math.min(brush.maxs[1], distance)
			elseif (x < -0.999) then
				brush.mins[1] = math.max(brush.mins[1], -distance)
			elseif (y > 0.999) then
				brush.maxs[2] = math.min(brush.maxs[2], distance)
			elseif (y < -0.999) then
				brush.mins[2] = math.max(brush.mins[2], -distance)
			elseif (z > 0.999) then
				brush.maxs[3] = math.min(brush.maxs[3], distance)
			elseif (z < -0.999) then
				brush.mins[3] = math.max(brush.mins[3], -distance)
			else
				brush.planes[#brush.planes + 1] = {x, y, z, distance}
			end
		end

		result.brushes[#result.brushes + 1] = brush
	end

	-- The brushes of a model are only listed in the leafs of its tree
	local function AddModel(model, origin)
		local stack = {Long(models, model * 48 + 36)}

		while (#stack > 0) do
			local node = table.remove(stack)

			if (node >= 0) then
				stack[#stack + 1] = Long(nodes, node * 32 + 4)
				stack[#stack + 1] = Long(nodes, node * 32 + 8)
			else
				local leaf = (-1 - node) * leafSize
				local first = UShort(leafs, leaf + 24)

				for i = first, first + UShort(leafs, leaf + 26) - 1 do
					local brush = UShort(lumps[LUMP_LEAFBRUSHES], i * 2)

					if (!added[brush]) then
						added[brush] = true
						AddBrush(brush, origin)
					end
				end

				pause()
			end
		end
	end

	-- The name of the room behind every sign on a door, with the direction that the sign faces
	local function ReadSigns(model, door)
		local first = Long(models, model * 48 + 40)
		local center = {}

		for i = 1, 3 do
			center[i] = (Float(models, model * 48 + (i - 1) * 4) + Float(models, model * 48 + 8 + i * 4)) / 2
		end

		for i = first, first + Long(models, model * 48 + 44) - 1 do
			local face = i * 56
			local info = Short(faces, face + 10) * 72
			local texdata = Long(texinfo, info + 68) * 32
			local name = Long(lumps[LUMP_STRINGTABLE], Long(lumps[LUMP_TEXDATA], texdata + 12) * 4)
			local texture = lumps[LUMP_STRINGS]:match("^[^%z]*", name + 1):lower():gsub("\\", "/")
			local sign = self.signs[texture:match("[^/]*$")]

			if (sign) then
				-- the text is on the right half of the texture, the other leaf of a double door only shows the left one
				local u = Float(texinfo, info + 12)

				for axis = 1, 3 do
					u = u + Float(texinfo, info + (axis - 1) * 4) * center[axis]
				end

				if (u / Long(lumps[LUMP_TEXDATA], texdata + 16) % 1 > 0.5) then
					-- faces always point the same way as their plane
					local x, y = ReadPlane(UShort(faces, face))

					door.signs[#door.signs + 1] = {name = sign, x = x, y = y}
				end
			end
		end
	end

	AddModel(0, {0, 0, 0})

	result.mins = {Float(models, 0), Float(models, 4), Float(models, 8)}
	result.maxs = {Float(models, 12), Float(models, 16), Float(models, 20)}

	for _, entity in ipairs(ParseEntities(lumps[LUMP_ENTITIES])) do
		local class = entity.classname or ""
		local model = tonumber((entity.model or ""):match("^%*(%d+)$"))
		local origin = ParseVector(entity.origin)

		if (model and STATIC_CLASSES[class]) then
			AddModel(model, origin)
		elseif (DOOR_CLASSES[class]) then
			local door = {signs = {}, mins = {}, maxs = {}}

			if (model) then
				for i = 1, 3 do
					door.mins[i] = Float(models, model * 48 + (i - 1) * 4) + origin[i]
					door.maxs[i] = Float(models, model * 48 + 8 + i * 4) + origin[i]
				end

				ReadSigns(model, door)
			else
				self:GetPropDoorBounds(entity, origin, door)
			end

			result.doors[#result.doors + 1] = door
		elseif (class:find("^info_player_") or class == "info_node") then
			result.seeds[#result.seeds + 1] = origin
		end

		pause()
	end

	return result
end

-- Doors that are models, their origin is at the hinges
function PLUGIN:GetPropDoorBounds(entity, origin, door)
	local model = entity.model and ClientsideModel(entity.model)
	local mins, maxs = Vector(-4, 0, -54), Vector(4, 48, 54)

	if (IsValid(model)) then
		mins, maxs = model:GetModelBounds()
		model:Remove()
	end

	local angles = ParseVector(entity.angles)

	local matrix = Matrix()
	matrix:SetTranslation(Vector(origin[1], origin[2], origin[3]))
	matrix:SetAngles(Angle(angles[1], angles[2], angles[3]))

	door.mins, door.maxs = {math.huge, math.huge, math.huge}, {-math.huge, -math.huge, -math.huge}

	for i = 0, 7 do
		local corner = matrix * Vector(
			i % 2 == 0 and mins.x or maxs.x,
			math.floor(i / 2) % 2 == 0 and mins.y or maxs.y,
			i < 4 and mins.z or maxs.z
		)

		for axis = 1, 3 do
			door.mins[axis] = math.min(door.mins[axis], corner[axis])
			door.maxs[axis] = math.max(door.maxs[axis], corner[axis])
		end
	end
end
