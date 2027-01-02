local PLUGIN = PLUGIN

-- Looks at the map from above in small squares ("cells"), walks through everything that can be reached without opening a
-- door, and calls every part of it a room.

local STEP = 18 -- how high people can step
local HEADROOM = 64
local TILE = 16 -- brushes are sorted into tiles this many cells wide
local MAX_COLUMNS = 1500000
local MAX_CELLS = 700000
local WALL = 8 -- the thinnest wall that can't be missed

local DOOR_HEIGHT = 72
local DOOR_THICKNESS = 32
local DOOR_GAP = 8 -- between the two halves of a double door

local FLOOR_HEIGHT = 128 -- least height between two floors
local FLOOR_SHARE = 0.02 -- a floor needs at least this part of everything that can be walked on
local MIN_ROOM = 64 * 64
local MAX_HOLE = 192 * 192 -- pillars and furniture up to this size are filled in
local MAX_SIGN_DISTANCE = 96
local CORRIDOR_DOORS = 3
local CORRIDOR_SHAPE = 2 -- how many times longer than wide
local MIN_LEDGE = 4 -- smaller differences in height are only thresholds and uneven floors

local floor, min, max = math.floor, math.min, math.max

-- All the cells. Every gap between a floor and a ceiling is an index in these tables.
local function CreateColumns(map, cell, pause)
	local originX, originY = floor(map.mins[1] / cell) * cell, floor(map.mins[2] / cell) * cell
	local width = math.ceil((map.maxs[1] - originX) / cell) + 1
	local height = math.ceil((map.maxs[2] - originY) / cell) + 1
	local tilesWide = math.ceil(width / TILE)
	local tiles = {}
	-- with bigger cells the walls have to be thicker, or some of them would fall between two cells
	local grow = max(cell - WALL, 0) / 2

	for _, brush in ipairs(map.brushes) do
		local mins, maxs = brush.mins, brush.maxs

		for y = max(floor((mins[2] - grow - originY) / cell / TILE), 0), min(floor((maxs[2] + grow - originY) / cell / TILE), floor(height / TILE)) do
			for x = max(floor((mins[1] - grow - originX) / cell / TILE), 0), min(floor((maxs[1] + grow - originX) / cell / TILE), tilesWide - 1) do
				local index = y * tilesWide + x
				local tile = tiles[index]

				if (!tile) then
					tile = {}
					tiles[index] = tile
				end

				tile[#tile + 1] = brush
			end
		end

		pause()
	end

	local columns = {
		cell = cell, originX = originX, originY = originY, width = width, height = height,
		first = {}, count = {}, -- by column
		column = {}, z = {}, ceiling = {}, sky = {} -- by gap
	}

	local function Sort(a, b)
		return a[1] < b[1]
	end

	-- Finds the gaps of a column, only the ones that someone gets to are ever needed
	function columns:Load(column)
		local x = self.originX + (column % width + 0.5) * cell
		local y = self.originY + (floor(column / width) + 0.5) * cell
		local solids = {}

		for _, brush in ipairs(tiles[floor(floor(column / width) / TILE) * tilesWide + floor(column % width / TILE)] or {}) do
			local mins, maxs = brush.mins, brush.maxs

			if (x >= mins[1] - grow and x <= maxs[1] + grow and y >= mins[2] - grow and y <= maxs[2] + grow) then
				local low, high = mins[3], maxs[3]

				for _, plane in ipairs(brush.planes) do
					local nx, ny, nz = plane[1], plane[2], plane[3]
					local rest = plane[4] - nx * x - ny * y

					if (nz > 0.001) then
						high = min(high, rest / nz)
					elseif (nz < -0.001) then
						low = max(low, rest / nz)
					elseif (rest < -(math.abs(nx) + math.abs(ny)) * grow) then
						high = low
						break
					end
				end

				if (high > low) then
					solids[#solids + 1] = {low, high, brush.bSky}
				end
			end
		end

		table.sort(solids, Sort)

		local top
		self.first[column] = #self.z + 1

		for _, solid in ipairs(solids) do
			if (top and solid[1] - top >= HEADROOM) then
				local gap = #self.z + 1

				self.column[gap] = column
				self.z[gap] = top
				self.ceiling[gap] = solid[1]
				self.sky[gap] = solid[3] or false
			end

			top = max(top or solid[2], solid[2])
		end

		-- whatever is above the last one is outside of the map
		self.count[column] = #self.z - self.first[column] + 1
	end

	-- The gap that someone at this height would stand in, nothing if there's no floor close enough
	function columns:Find(column, z, tolerance)
		if (!self.first[column]) then
			self:Load(column)
		end

		local best, bestDistance

		for gap = self.first[column], self.first[column] + self.count[column] - 1 do
			local distance = math.abs(self.z[gap] - z)

			if (distance <= tolerance and (!best or distance < bestDistance)) then
				best, bestDistance = gap, distance
			end
		end

		return best
	end

	function columns:GetColumn(x, y)
		x, y = floor((x - originX) / cell), floor((y - originY) / cell)

		if (x >= 0 and y >= 0 and x < width and y < height) then
			return y * width + x
		end
	end

	return columns
end

-- Puts the halves of double doors together and leaves out things that only work like a door, like shutters and lids
local function GetDoors(map)
	local doors = {}

	for _, door in ipairs(map.doors) do
		local sizeX, sizeY = door.maxs[1] - door.mins[1], door.maxs[2] - door.mins[2]

		if (door.maxs[3] - door.mins[3] >= DOOR_HEIGHT and min(sizeX, sizeY) <= DOOR_THICKNESS) then
			door.axis = sizeX < sizeY and 1 or 2 -- the direction people walk through it
			doors[#doors + 1] = door
		end
	end

	local i = 1

	while (i <= #doors) do
		local door = doors[i]
		local along = 3 - door.axis
		local bMerged = false

		for j = #doors, i + 1, -1 do
			local other = doors[j]

			if (other.axis == door.axis and math.abs(other.mins[3] - door.mins[3]) < STEP
			and math.abs(other.mins[door.axis] - door.mins[door.axis]) < DOOR_GAP
			and other.mins[along] <= door.maxs[along] + DOOR_GAP and other.maxs[along] >= door.mins[along] - DOOR_GAP) then
				for axis = 1, 3 do
					door.mins[axis] = min(door.mins[axis], other.mins[axis])
					door.maxs[axis] = max(door.maxs[axis], other.maxs[axis])
				end

				for _, sign in ipairs(other.signs) do
					door.signs[#door.signs + 1] = sign
				end

				table.remove(doors, j)
				bMerged = true
			end
		end

		-- it's wider now and could touch another one
		if (!bMerged) then
			i = i + 1
		end
	end

	return doors
end

-- The floors with the most space on them, from the top to the bottom
local function FindFloors(columns, reached)
	local heights, sorted = {}, {}

	for _, gap in ipairs(reached) do
		-- the outside is rarely flat and much bigger than everything else
		if (!columns.sky[gap]) then
			local z = floor(columns.z[gap] / 16 + 0.5) * 16
			heights[z] = (heights[z] or 0) + 1
		end
	end

	local total = 0

	for z, count in pairs(heights) do
		sorted[#sorted + 1] = {z = z, count = count}
		total = total + count
	end

	table.sort(sorted, function(a, b)
		if (a.count == b.count) then return a.z < b.z end

		return a.count > b.count
	end)

	local floors = {}

	for _, height in ipairs(sorted) do
		local bFree = #floors == 0 or height.count >= total * FLOOR_SHARE

		for _, other in ipairs(floors) do
			bFree = bFree and math.abs(other.z - height.z) >= FLOOR_HEIGHT
		end

		if (bFree) then
			floors[#floors + 1] = {z = height.z}
		end
	end

	-- a map that is only outside
	if (#floors == 0) then
		floors[1] = {z = columns.z[reached[1]] or 0}
	end

	table.sort(floors, function(a, b) return a.z > b.z end)

	return floors
end

-- The floor that a height belongs to
function PLUGIN:GetFloor(floors, z)
	for i, info in ipairs(floors) do
		if (z >= info.z - 32) then
			return i
		end
	end

	return #floors
end

-- Turns the cells of every room into as few rectangles and lines as possible, and puts them into the room with these keys
local function CreateShapes(columns, rooms, grid, rectsKey, linesKey, pause)
	local width, cell = columns.width, columns.cell
	local originX, originY = columns.originX, columns.originY

	for _, room in ipairs(rooms) do
		local rects, lines = {}, {}
		room[rectsKey], room[linesKey] = rects, lines

		local open = {} -- rectangles that the next row could make longer
		local sides = {{}, {}} -- vertical lines that go on, left and right

		for y = room.minY, room.maxY + 1 do
			local row = y * width
			local nextOpen, nextSides = {}, {{}, {}}
			local x = room.minX

			while (x <= room.maxX) do
				if (grid[row + x] == room) then
					local start = x

					while (x <= room.maxX and grid[row + x] == room) do
						x = x + 1
					end

					local key = start * 65536 + x
					local rect = open[key]

					if (rect) then
						rect[4] = rect[4] + cell
					else
						rect = {originX + start * cell, originY + y * cell, (x - start) * cell, cell}
						rects[#rects + 1] = rect
					end

					nextOpen[key] = rect

					for side, position in ipairs({start, x}) do
						local line = sides[side][position]

						if (line) then
							line[4] = line[4] + cell
						else
							line = {originX + position * cell, originY + y * cell, 0, cell}
							lines[#lines + 1] = line
						end

						nextSides[side][position] = line
					end
				else
					x = x + 1
				end
			end

			-- the lines between this row and the one before it
			local line

			for column = room.minX, room.maxX do
				if ((grid[row + column] == room) != (grid[row - width + column] == room)) then
					if (line) then
						line[3] = line[3] + cell
					else
						line = {originX + column * cell, originY + y * cell, cell, 0}
						lines[#lines + 1] = line
					end
				else
					line = nil
				end
			end

			open, sides = nextOpen, nextSides
			pause()
		end
	end
end

-- Lines where the floor of a room gets higher or lower, which are mostly the steps of stairs
local function CreateSteps(columns, rooms, grid, solids, level, pause)
	local width, cell = columns.width, columns.cell

	local function IsStep(room, column, other)
		if (grid[column] != room or grid[other] != room or solids[column] or solids[other]) then return false end

		return math.abs(columns.z[level[column]] - columns.z[level[other]]) >= MIN_LEDGE
	end

	for _, room in ipairs(rooms) do
		local steps = {}
		local open = {} -- vertical lines that go on in the next row
		room.steps = steps

		for y = room.minY, room.maxY do
			local line

			for x = room.minX, room.maxX do
				local column = y * width + x

				if (IsStep(room, column, column - 1)) then
					if (open[x]) then
						open[x][4] = open[x][4] + cell
					else
						open[x] = {columns.originX + x * cell, columns.originY + y * cell, 0, cell}
						steps[#steps + 1] = open[x]
					end
				else
					open[x] = nil
				end

				if (IsStep(room, column, column - width)) then
					if (line) then
						line[3] = line[3] + cell
					else
						line = {columns.originX + x * cell, columns.originY + y * cell, cell, 0}
						steps[#steps + 1] = line
					end
				else
					line = nil
				end
			end

			pause()
		end
	end
end

-- The text of a room goes to where there's the most space around it
local function PlaceLabels(columns, rooms, grid, pause)
	local width = columns.width
	local distances = {}

	for _, room in ipairs(rooms) do
		for y = room.minY, room.maxY do
			for column = y * width + room.minX, y * width + room.maxX do
				if (grid[column] == room) then
					distances[column] = min(distances[column - 1] or 0, distances[column - width] or 0,
						distances[column - width - 1] or 0, distances[column - width + 1] or 0) + 1
				end
			end

			pause()
		end

		local middleX, middleY = (room.minX + room.maxX) / 2, (room.minY + room.maxY) / 2
		local best, bestDistance, bestOffset

		for y = room.maxY, room.minY, -1 do
			for column = y * width + room.maxX, y * width + room.minX, -1 do
				if (grid[column] == room) then
					local distance = min(distances[column], (distances[column + 1] or 0) + 1, (distances[column + width] or 0) + 1,
						(distances[column + width + 1] or 0) + 1, (distances[column + width - 1] or 0) + 1)
					local offset = (column % width - middleX) ^ 2 + (y - middleY) ^ 2

					distances[column] = distance

					if (!best or distance > bestDistance or (distance == bestDistance and offset < bestOffset)) then
						best, bestDistance, bestOffset = column, distance, offset
					end
				end
			end

			pause()
		end

		-- other rooms would count these as free space
		for y = room.minY, room.maxY do
			for column = y * width + room.minX, y * width + room.maxX do
				if (grid[column] == room) then
					distances[column] = nil
				end
			end
		end

		room.x = columns.originX + (best % width + 0.5) * columns.cell
		room.y = columns.originY + (floor(best / width) + 0.5) * columns.cell
		-- how wide the text can be
		room.space = bestDistance * 2 * columns.cell
	end
end

-- Pause is called all the time, so the work can be spread over many frames
function PLUGIN:Generate(pause, cell)
	local map = self:ReadMap(pause)
	if (!map) then return end

	local bRetry = cell != nil
	cell = cell or WALL

	while (!bRetry and cell < 16 and (map.maxs[1] - map.mins[1]) * (map.maxs[2] - map.mins[2]) / cell ^ 2 > MAX_COLUMNS) do
		cell = cell * 2
	end

	local columns = CreateColumns(map, cell, pause)
	local width = columns.width
	local doors = GetDoors(map)
	local closed = {} -- the doors in every column

	for _, door in ipairs(doors) do
		-- doors also have to be thick enough to not fall between two cells
		local grow = {0, 0}
		grow[door.axis] = max(cell - (door.maxs[door.axis] - door.mins[door.axis]), 0) / 2 + 0.01

		for y = floor((door.mins[2] - grow[2] - columns.originY) / cell + 0.5), math.ceil((door.maxs[2] + grow[2] - columns.originY) / cell - 0.5) - 1 do
			for x = floor((door.mins[1] - grow[1] - columns.originX) / cell + 0.5), math.ceil((door.maxs[1] + grow[1] - columns.originX) / cell - 0.5) - 1 do
				local column = y * width + x

				closed[column] = closed[column] or {}
				table.insert(closed[column], door)
			end
		end
	end

	local function IsClosed(gap)
		for _, door in ipairs(closed[columns.column[gap]] or {}) do
			if (columns.z[gap] < door.maxs[3] - STEP and columns.ceiling[gap] > door.mins[3] + STEP) then
				return true
			end
		end
	end

	-- Everything that people can get to. The outside comes last, it can be too big to finish.
	local reached, seen = {}, {}
	local inside, outside = {}, {}

	local function Reach(gap)
		if (gap and !seen[gap]) then
			seen[gap] = true

			if (!IsClosed(gap)) then
				local queue = columns.sky[gap] and outside or inside
				queue[#queue + 1] = gap
			end
		end
	end

	for _, seed in ipairs(map.seeds) do
		local column = columns:GetColumn(seed[1], seed[2])

		if (column) then
			Reach(columns:Find(column, seed[3], 32))
		end
	end

	for _, door in ipairs(doors) do
		for side = -1, 1, 2 do
			local position = {(door.mins[1] + door.maxs[1]) / 2, (door.mins[2] + door.maxs[2]) / 2}
			position[door.axis] = (side < 0 and door.mins or door.maxs)[door.axis] + side * 24

			local column = columns:GetColumn(position[1], position[2])

			if (column) then
				Reach(columns:Find(column, door.mins[3], STEP))
			end
		end
	end

	local neighbors = {-1, 1, -width, width}
	local insideRead, outsideRead = 1, 1

	while (#reached < MAX_CELLS) do
		local gap = inside[insideRead]

		if (gap) then
			insideRead = insideRead + 1
		else
			gap = outside[outsideRead]
			outsideRead = outsideRead + 1

			if (!gap) then break end
		end

		reached[#reached + 1] = gap

		local column = columns.column[gap]
		local x = column % width

		for i, offset in ipairs(neighbors) do
			local other = column + offset

			if (other >= 0 and other < width * columns.height and !(i == 1 and x == 0) and !(i == 2 and x == width - 1)) then
				local otherGap = columns:Find(other, columns.z[gap], STEP)

				if (otherGap and !seen[otherGap]
				and min(columns.ceiling[gap], columns.ceiling[otherGap]) - max(columns.z[gap], columns.z[otherGap]) >= HEADROOM) then
					Reach(otherGap)
				end
			end
		end

		pause()
	end

	if (#reached == 0) then return end

	-- big empty maps don't have small things that bigger cells could miss
	local bUnfinished = #reached >= MAX_CELLS

	if (bUnfinished and #doors == 0 and cell < 64) then
		return self:Generate(pause, cell * 2)
	end

	local result = {cell = cell, floors = FindFloors(columns, reached), rooms = {}, doors = {}}
	local levels = {} -- the gap that is shown in every column, by floor

	for i = 1, #result.floors do
		levels[i] = {}
	end

	for _, gap in ipairs(reached) do
		local z, column = columns.z[gap], columns.column[gap]
		local index = self:GetFloor(result.floors, z)
		local level, height = levels[index], result.floors[index].z

		-- catwalks don't cover the floor below them
		if (!level[column] or math.abs(z - height) < math.abs(columns.z[level[column]] - height)) then
			level[column] = gap
		end

		pause()
	end

	local grids = {}

	for index, level in ipairs(levels) do
		local grid, rooms = {}, {}
		grids[index] = grid

		for _, start in ipairs(reached) do
			local startColumn = columns.column[start]

			if (level[startColumn] == start and !grid[startColumn]) then
				local room = {floor = index, minX = math.huge, minY = math.huge, maxX = 0, maxY = 0}
				local queue, read, sky = {startColumn}, 1, 0
				grid[startColumn] = room

				while (queue[read]) do
					local column = queue[read]
					local gap = level[column]
					local x, y = column % width, floor(column / width)

					read = read + 1
					sky = sky + (columns.sky[gap] and 1 or 0)
					room.minX, room.maxX = min(room.minX, x), max(room.maxX, x)
					room.minY, room.maxY = min(room.minY, y), max(room.maxY, y)

					for i, offset in ipairs(neighbors) do
						local other = column + offset
						local otherGap = level[other]

						if (otherGap and !grid[other] and !(i == 1 and x == 0) and !(i == 2 and x == width - 1)
						and math.abs(columns.z[gap] - columns.z[otherGap]) <= STEP) then
							grid[other] = room
							queue[#queue + 1] = other
						end
					end

					pause()
				end

				room.area = #queue * cell ^ 2
				room.bOutside = sky > #queue / 2

				if (room.area >= MIN_ROOM and !(room.bOutside and bUnfinished and #doors > 0)) then
					rooms[#rooms + 1] = room
				else
					-- stays in the grid so it isn't looked at again, but nothing is drawn for it
					room.bHidden = true
				end
			end

			pause()
		end

		-- fills the holes that pillars and furniture leave in a room, they are drawn on top of it
		local checked, solids = {}, {}

		for _, room in ipairs(rooms) do
			for y = room.minY, room.maxY do
				for startColumn = y * width + room.minX, y * width + room.maxX do
					if (grid[startColumn] == room) then
						local start = startColumn + 1

						if (!checked[start] and (!grid[start] or grid[start].bHidden)) then
							local queue, read, bHole = {start}, 1, true
							checked[start] = true

							while (queue[read] and bHole) do
								local column = queue[read]
								read = read + 1

								for _, offset in ipairs(neighbors) do
									local other = column + offset

									if (grid[other] and !grid[other].bHidden) then
										bHole = bHole and grid[other] == room
									elseif (!checked[other]) then
										checked[other] = true
										queue[#queue + 1] = other
									end
								end

								bHole = bHole and #queue * cell ^ 2 <= MAX_HOLE
							end

							if (bHole) then
								for _, column in ipairs(queue) do
									grid[column] = room
									solids[column] = room
								end
							end
						end
					end
				end

				pause()
			end
		end

		CreateShapes(columns, rooms, grid, "rects", "lines", pause)
		CreateShapes(columns, rooms, solids, "solids", "solidLines", pause)
		CreateSteps(columns, rooms, grid, solids, level, pause)
		PlaceLabels(columns, rooms, grid, pause)

		for _, room in ipairs(rooms) do
			result.rooms[#result.rooms + 1] = room
			room.doors = 0
			room.names = {}
		end
	end

	-- The room on one side of a door
	local function FindRoom(door, side)
		local index = self:GetFloor(result.floors, door.mins[3])

		for distance = cell, MAX_SIGN_DISTANCE, cell do
			for _, offset in ipairs({0, -24, 24}) do
				local position = {(door.mins[1] + door.maxs[1]) / 2, (door.mins[2] + door.maxs[2]) / 2}
				position[door.axis] = (side < 0 and door.mins or door.maxs)[door.axis] + side * distance
				position[3 - door.axis] = position[3 - door.axis] + offset

				local room = grids[index][columns:GetColumn(position[1], position[2]) or -1]

				if (room and !room.bHidden) then
					return room
				end
			end
		end
	end

	for _, door in ipairs(doors) do
		local sides = {[-1] = FindRoom(door, -1), [1] = FindRoom(door, 1)}

		-- targets and the insides of elevators have the same room on both sides
		if (sides[-1] != sides[1]) then
			local index = self:GetFloor(result.floors, door.mins[3])
			local entry = {
				floor = index,
				x = door.mins[1], y = door.mins[2],
				w = door.maxs[1] - door.mins[1], h = door.maxs[2] - door.mins[2]
			}

			for _, room in pairs(sides) do
				room.doors = room.doors + 1
			end

			-- people who read a sign are in front of it, so the room is on the other side
			for _, sign in ipairs(door.signs) do
				local side = (door.axis == 1 and sign.x or sign.y) > 0 and -1 or 1
				local room = sides[side]

				if (room) then
					room.names[sign.name] = (room.names[sign.name] or 0) + 1
				end
			end

			result.doors[#result.doors + 1] = entry
		end
	end

	for _, room in ipairs(result.rooms) do
		local most = 0

		for name, count in SortedPairs(room.names) do
			if (count > most) then
				room.name, most = name, count
			end
		end

		local long, short = room.maxX - room.minX + 1, room.maxY - room.minY + 1

		if (long < short) then
			long, short = short, long
		end

		if (!room.name and !room.bOutside and room.doors >= CORRIDOR_DOORS and long >= short * CORRIDOR_SHAPE) then
			room.bCorridor = true
		end

		room.minX, room.maxX = columns.originX + room.minX * cell, columns.originX + (room.maxX + 1) * cell
		room.minY, room.maxY = columns.originY + room.minY * cell, columns.originY + (room.maxY + 1) * cell
		room.names = nil
	end

	return result
end
