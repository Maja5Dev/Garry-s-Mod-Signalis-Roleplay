local PLUGIN = PLUGIN

local CACHE_FOLDER = "helix/facilitymap"
local CACHE_VERSION = 2 -- has to go up when the generator makes something different
local FRAME_TIME = 0.008 -- seconds of every frame that making the map can take
local NAME_OVERLAP = 1.1 -- names can be a bit wider than their room

local RULER = 24 -- width of the strips with the letters and numbers of the sectors
local SECTOR = 512
local METER = 52.49 -- units
local STRIPE = 24 -- space between the stripes of the rock
local SLAB_STEP = 2 -- size of one "pixel" of the symbols

local drawRect, floor = surface.DrawRect, math.floor

local color_door = Color(40, 200, 220)
local color_rock = Color(17, 17, 17)
local color_stripe = Color(28, 27, 27)
local color_room = Color(44, 39, 41)
local color_outside = Color(20, 20, 24)
local color_outsideLine = Color(65, 65, 70)
local color_solid = Color(74, 68, 69)
local color_detail = Color(112, 104, 104)

-- The entry for this map in a table with the beginnings of map names
local function GetMapEntry(entries)
	for prefix, entry in pairs(entries) do
		if (game.GetMap():lower():StartsWith(prefix)) then
			return entry
		end
	end

	return {}
end

-- Gives names to everything after it's loaded, so changing them doesn't need a new map
function PLUGIN:SetMap(map)
	for i, info in ipairs(map.floors) do
		info.name = L("facilityMapFloor", #map.floors - i + 1)

		for _, named in ipairs(GetMapEntry(self.floors)) do
			if (math.abs(named.z - info.z) <= 32) then
				info.name = named.name
				info.color = named.color
			end
		end
	end

	self.map = map

	-- the first sector is in the top left corner of the building
	map.left, map.top = math.huge, -math.huge

	for pass = 1, 2 do
		for _, room in ipairs(map.rooms) do
			if (pass == 2 or !room.bOutside) then
				map.left, map.top = math.min(map.left, room.minX), math.max(map.top, room.maxY)
			end
		end

		if (map.left < math.huge) then break end
	end

	for _, named in ipairs(GetMapEntry(self.rooms)) do
		local room = self:FindRoom(self:GetFloor(map.floors, named.z), named.x, named.y)

		if (room) then
			room.name = named.name
		end
	end
end

function PLUGIN:FindRoom(index, x, y)
	for _, room in ipairs(self.map.rooms) do
		if (room.floor == index and x >= room.minX and x < room.maxX and y >= room.minY and y < room.maxY) then
			for _, rect in ipairs(room.rects) do
				if (x >= rect[1] and y >= rect[2] and x < rect[1] + rect[3] and y < rect[2] + rect[4]) then
					return room
				end
			end
		end
	end
end

-- Areas made by the staff are more important than the signs
function PLUGIN:GetRoomName(room)
	local position = Vector(room.x, room.y, self.map.floors[room.floor].z + 40)

	for id, area in pairs(ix.area.stored) do
		if (area.type == "area" and area.properties.display and position:WithinAABox(area.startPosition, area.endPosition)) then
			return id
		end
	end

	return room.name or room.bOutside and L("facilityMapOutside") or room.bCorridor and L("facilityMapCorridor")
end

-- The letter of a column, AA comes after Z. Nothing for everything that's left of the building
local function GetSectorLetter(column)
	if (column < 0) then return end

	return (column >= 26 and string.char(64 + math.floor(column / 26) % 26) or "") .. string.char(65 + column % 26)
end

-- Like "C4"
function PLUGIN:GetSector(x, y)
	local letter = GetSectorLetter(math.floor((x - self.map.left) / SECTOR))
	local row = math.floor((self.map.top - y) / SECTOR) + 1

	return letter and row > 0 and letter .. row
end

-- The symbol for the name of a room, see PLUGIN.symbols
function PLUGIN:GetSymbol(name)
	name = name:lower()

	for _, info in ipairs(self.symbols) do
		for _, part in ipairs(info.names) do
			if (name:find(part, 1, true)) then
				return info.symbol
			end
		end
	end
end

-- Takes the map from the last time if it's still the same, and makes it otherwise
function PLUGIN:LoadMap()
	if (self.map or self.bFailed or self.thread) then return end

	local version = self:GetMapVersion()

	if (!version) then
		self.bFailed = true
		return
	end

	version = CACHE_VERSION .. "_" .. version

	local path = CACHE_FOLDER .. "/" .. game.GetMap():lower() .. ".txt"
	local cached = file.Read(path, "DATA")
	cached = cached and util.JSONToTable(util.Decompress(cached) or "")

	if (cached and cached.version == version) then
		self:SetMap(cached)
		return
	end

	local frameEnd = 0
	local calls = 0

	self.thread = coroutine.create(function()
		return self:Generate(function()
			calls = calls + 1

			-- this runs for every cell, the time doesn't have to be checked that often
			if (calls % 32 == 0 and SysTime() > frameEnd) then
				coroutine.yield()
			end
		end)
	end)

	hook.Add("Think", "ixFacilityMap", function()
		frameEnd = SysTime() + FRAME_TIME

		local bSuccess, map = coroutine.resume(self.thread)

		if (bSuccess and coroutine.status(self.thread) != "dead") then return end

		hook.Remove("Think", "ixFacilityMap")
		self.thread = nil

		if (!bSuccess or !map) then
			self.bFailed = true

			if (!bSuccess) then
				ErrorNoHalt("The facility map couldn't be made: " .. tostring(map) .. "\n")
			end

			return
		end

		map.version = version

		file.CreateDir(CACHE_FOLDER)
		file.Write(path, util.Compress(util.TableToJSON(map)))

		self:SetMap(map)
	end)
end

local PANEL = {}

function PANEL:Init()
	self:Dock(FILL)
	self:SetCursor("sizeall")

	self.header = ix.util.UIScale(40)
	self.footer = ix.util.UIScale(44) + 52

	self.list = self:Add("Panel")
	self.list:Dock(RIGHT)
	self.list:DockMargin(0, self.header + 16, 16, 16)
	self.list:SetWide(ix.util.UIScale(270))
	self.list:SetMouseInputEnabled(true)

	self.names = {}
	self.symbols = {}
	self.nextUpdate = 0

	PLUGIN:LoadMap()
end

function PANEL:CreateFloors()
	self.bReady = true

	for i, info in ipairs(PLUGIN.map.floors) do
		local button = self.list:Add("DButton")
		button:Dock(TOP)
		button:SetTall(ix.util.UIScale(40))
		button:SetText("")
		button.DoClick = function()
			self:SetFloor(i)
		end
		button.Paint = function(this, width, height)
			self:DrawFloorButton(i, info, width, height, this:IsHovered())
		end

		self.listBottom = self.header + 16 + i * button:GetTall()
	end

	for _, room in ipairs(PLUGIN.map.rooms) do
		local name = PLUGIN:GetRoomName(room)

		self.names[room] = name
		self.symbols[room] = name and PLUGIN:GetSymbol(name)
	end

	self:UpdatePlayer()
	self:SetFloor(self.playerFloor)
end

-- The space that the map has next to the list and between the rulers
function PANEL:GetView()
	return RULER, self.header + RULER, self:GetWide() - self.list:GetWide() - 32, self:GetTall() - self.footer
end

-- Shows the whole floor
function PANEL:SetFloor(index)
	self.floor = index

	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge

	-- the outside would make the rooms tiny, it only counts when there's nothing else
	for pass = 1, 2 do
		for _, room in ipairs(PLUGIN.map.rooms) do
			if (room.floor == index and (pass == 2 or !room.bOutside)) then
				minX, minY = math.min(minX, room.minX), math.min(minY, room.minY)
				maxX, maxY = math.max(maxX, room.maxX), math.max(maxY, room.maxY)
			end
		end

		if (minX < maxX) then break end
	end

	if (minX >= maxX) then
		minX, minY, maxX, maxY = -512, -512, 512, 512
	end

	local left, top, right, bottom = self:GetView()
	local width, height = math.max(right - left - 48, 64), math.max(bottom - top - 48, 64)

	self.zoom = math.min(width / (maxX - minX), height / (maxY - minY))
	self.minZoom = self.zoom * 0.25
	self.centerX, self.centerY = (minX + maxX) / 2, (minY + maxY) / 2
end

function PANEL:UpdatePlayer()
	local position = LocalPlayer():GetPos()

	self.playerFloor = PLUGIN:GetFloor(PLUGIN.map.floors, position.z)
	self.playerRoom = PLUGIN:FindRoom(self.playerFloor, position.x, position.y)
end

-- Where the center of the map is on the panel
function PANEL:GetMiddle()
	local left, top, right, bottom = self:GetView()

	return (left + right) / 2, (top + bottom) / 2
end

function PANEL:ToScreen(x, y)
	local middleX, middleY = self:GetMiddle()

	return math.Round(middleX + (x - self.centerX) * self.zoom), math.Round(middleY - (y - self.centerY) * self.zoom)
end

function PANEL:ToWorld(x, y)
	local middleX, middleY = self:GetMiddle()

	return self.centerX + (x - middleX) / self.zoom, self.centerY - (y - middleY) / self.zoom
end

function PANEL:Think()
	if (!PLUGIN.map) then return end

	if (!self.bReady) then
		-- the size isn't known until the menu is laid out
		if (self:GetWide() < 100) then return end

		self:CreateFloors()
	end

	if (self.nextUpdate < RealTime()) then
		self.nextUpdate = RealTime() + 0.25
		self:UpdatePlayer()
	end

	if (self.dragX) then
		if (!input.IsMouseDown(MOUSE_LEFT)) then
			self.dragX = nil
			self:MouseCapture(false)
			return
		end

		local x, y = self:CursorPos()

		self.centerX = self.centerX - (x - self.dragX) / self.zoom
		self.centerY = self.centerY + (y - self.dragY) / self.zoom
		self.dragX, self.dragY = x, y
	end
end

function PANEL:OnMousePressed(key)
	if (!self.bReady) then return end

	if (key == MOUSE_LEFT) then
		self.dragX, self.dragY = self:CursorPos()
		self:MouseCapture(true)
	elseif (key == MOUSE_RIGHT) then
		local position = LocalPlayer():GetPos()

		self:UpdatePlayer()

		if (self.floor != self.playerFloor) then
			self:SetFloor(self.playerFloor)
		end

		self.centerX, self.centerY = position.x, position.y
	end
end

function PANEL:OnMouseWheeled(delta)
	if (!self.bReady) then return end

	-- whatever is under the cursor stays there
	local x, y = self:CursorPos()
	local worldX, worldY = self:ToWorld(x, y)

	self.zoom = math.Clamp(self.zoom * 1.2 ^ delta, self.minZoom, 1)

	local newX, newY = self:ToWorld(x, y)

	self.centerX, self.centerY = self.centerX + worldX - newX, self.centerY + worldY - newY

	return true
end

-- Rectangles of the map, all of them can be made bigger by some pixels. There are thousands of these in every frame, so this
-- does the same as ToScreen without asking for the layout every time
function PANEL:DrawRects(rects, grow)
	local middleX, middleY = self:GetMiddle()
	local zoom = self.zoom
	local offsetX, offsetY = middleX - self.centerX * zoom + 0.5, middleY + self.centerY * zoom + 0.5

	for _, rect in ipairs(rects) do
		local left, bottom = floor(offsetX + rect[1] * zoom), floor(offsetY - rect[2] * zoom)
		local right, top = floor(offsetX + (rect[1] + rect[3]) * zoom), floor(offsetY - (rect[2] + rect[4]) * zoom)

		drawRect(left - grow, top - grow, right - left + grow * 2, bottom - top + grow * 2)
	end
end

-- Lines are rectangles without a width or height, this makes them visible
function PANEL:DrawLines(lines, size)
	local middleX, middleY = self:GetMiddle()
	local zoom = self.zoom
	local offsetX, offsetY = middleX - self.centerX * zoom + 0.5, middleY + self.centerY * zoom + 0.5

	for _, line in ipairs(lines) do
		local left, bottom = floor(offsetX + line[1] * zoom), floor(offsetY - line[2] * zoom)
		local right, top = floor(offsetX + (line[1] + line[3]) * zoom), floor(offsetY - (line[2] + line[4]) * zoom)

		drawRect(left, top, right - left + size, bottom - top + size)
	end
end

-- The rock around the building, it moves with the map
function PANEL:DrawRock(width, height)
	surface.SetDrawColor(color_rock)
	surface.DrawRect(0, 0, width, height)

	local x, y = self:ToScreen(0, 0)

	draw.NoTexture()
	surface.SetDrawColor(color_stripe)

	for left = (x + y) % STRIPE - STRIPE, width + height, STRIPE do
		surface.DrawPoly({
			{x = left, y = 0},
			{x = left + STRIPE / 2, y = 0},
			{x = left + STRIPE / 2 - height, y = height},
			{x = left - height, y = height}
		})
	end
end

function PANEL:DrawRoom(room)
	local color = room.bOutside and color_outside or color_room

	if (room == self.playerRoom) then
		local accent = ix.config.Get("color")
		color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45)
	elseif (room == self.hovered) then
		color = Color(color.r + 18, color.g + 18, color.b + 18)
	end

	surface.SetDrawColor(color)
	self:DrawRects(room.rects, 0)

	surface.SetDrawColor(color_detail)
	self:DrawLines(room.steps, 1)

	surface.SetDrawColor(color_solid)
	self:DrawRects(room.solids, 0)
	surface.SetDrawColor(color_detail)
	self:DrawLines(room.solidLines, 1)

	surface.SetDrawColor(room.bOutside and color_outsideLine or Schema.ui.white)
	self:DrawLines(room.lines, 2)
end

-- A bar in a gap of the wall, the ones that need a card are cut through like the blocked doors of the game
local function DrawDoor(x, y, width, height, color, bLocked)
	surface.SetDrawColor(Schema.ui.black)
	surface.DrawRect(x - 2, y - 2, width + 4, height + 4)
	surface.SetDrawColor(color)
	surface.DrawRect(x, y, width, height)

	if (!bLocked or math.max(width, height) < 12) then return end

	surface.SetDrawColor(Schema.ui.black)

	for i = 0, math.min(width, height) - 1, 2 do
		if (width > height) then
			surface.DrawRect(x + math.floor(width / 2) + 1 - i, y + i, 4, 2)
		else
			surface.DrawRect(x + i, y + math.floor(height / 2) + 1 - i, 2, 4)
		end
	end
end

function PANEL:DrawDoors()
	local map = PLUGIN.map

	for _, door in ipairs(map.doors) do
		if (door.floor == self.floor) then
			-- other plugins can mark doors, like the ones that need a card
			local color = hook.Run("GetFacilityMapDoorColor", door, map.floors[door.floor].z)
			local left, bottom = self:ToScreen(door.x, door.y)
			local right, top = self:ToScreen(door.x + door.w, door.y + door.h)
			local width, height = math.max(right - left, 6), math.max(bottom - top, 6)

			DrawDoor(math.floor((left + right - width) / 2), math.floor((top + bottom - height) / 2), width, height,
				color or color_door, color != nil)
		end
	end
end

-- Pixels in a row are drawn as one
local function DrawSymbol(symbol, x, y, size)
	for row, pixels in ipairs(symbol) do
		local first, last = pixels:find("#+")

		while (first) do
			surface.DrawRect(x + (first - 1) * size, y + (row - 1) * size, (last - first + 1) * size, size)
			first, last = pixels:find("#+", last + 1)
		end
	end
end

-- Names that don't fit are only shown for the room under the cursor, the symbols need even more space
function PANEL:DrawName(room)
	local name = self.names[room]
	if (!name) then return end

	local lines = {name:utf8upper()}
	local space = (room.maxX - room.minX) * self.zoom * NAME_OVERLAP
	local spaceY = (room.maxY - room.minY) * self.zoom

	surface.SetFont("ixSignalisSmall")

	if (surface.GetTextSize(lines[1]) > space) then
		lines = lines[1]:Split(" ")
	end

	local width = 0

	for _, line in ipairs(lines) do
		width = math.max(width, (surface.GetTextSize(line)))
	end

	local _, height = surface.GetTextSize("A")
	local x, y = self:ToScreen(room.x, room.y)
	local color = (room.name or room == self.playerRoom) and Schema.ui.white or Schema.ui.line
	local symbol = self.symbols[room]
	local symbolWidth, symbolHeight = 0, 0

	if (symbol) then
		symbolWidth, symbolHeight = #symbol[1] * SLAB_STEP, #symbol * SLAB_STEP
	end

	local bName = width <= space and height * #lines <= spaceY

	if (!bName) then
		-- small rooms can still have a symbol
		if (symbol and symbolWidth + 8 <= space / NAME_OVERLAP and symbolHeight + 8 <= spaceY) then
			surface.SetDrawColor(color)
			DrawSymbol(symbol, x - math.floor(symbolWidth / 2), y - math.floor(symbolHeight / 2), SLAB_STEP)
		end

		return
	end

	local textHeight = height * #lines
	local top = y - math.floor(textHeight / 2)

	if (symbol and textHeight + symbolHeight + 16 <= spaceY) then
		top = y - math.floor((textHeight + symbolHeight + 4) / 2)

		surface.SetDrawColor(color)
		DrawSymbol(symbol, x - math.floor(symbolWidth / 2), top, SLAB_STEP)
		top = top + symbolHeight + 4
	end

	-- furniture would make it hard to read
	surface.SetDrawColor(0, 0, 0, 150)
	surface.DrawRect(x - math.floor(width / 2) - 3, top - 1, width + 6, textHeight + 2)

	for i, line in ipairs(lines) do
		draw.SimpleText(line, "ixSignalisSmall", x, top + (i - 1) * height, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	end
end

-- The corners around a room
function PANEL:DrawSelector(room)
	local left, bottom = self:ToScreen(room.minX, room.minY)
	local right, top = self:ToScreen(room.maxX, room.maxY)
	local grow = 8 + math.floor(RealTime() * 2) % 2 * 2
	local length = 12

	left, top, right, bottom = left - grow, top - grow, right + grow, bottom + grow

	surface.SetDrawColor(Schema.ui.white)

	for _, y in ipairs({top, bottom - 3}) do
		surface.DrawRect(left, y, length, 3)
		surface.DrawRect(right - length, y, length, 3)
	end

	for _, y in ipairs({top, bottom - length}) do
		surface.DrawRect(left, y, 3, length)
		surface.DrawRect(right - 3, y, 3, length)
	end
end

-- The marker of the game, its tip is where the player is looking
local function DrawMarker(x, y, yaw, size, color)
	local cos, sin = math.cos(yaw), math.sin(yaw)

	draw.NoTexture()

	for pass = 1, 2 do
		local scale = pass == 1 and size or size * 0.6
		local points = {}

		-- clockwise on the screen
		for i, point in ipairs({{1.2, 0}, {0.2, -0.8}, {-1, -0.8}, {-1, 0.8}, {0.2, 0.8}}) do
			points[i] = {
				x = x + (point[1] * cos - point[2] * sin) * scale,
				y = y - (point[1] * sin + point[2] * cos) * scale
			}
		end

		surface.SetDrawColor(pass == 1 and Schema.ui.white or color)
		surface.DrawPoly(points)
	end
end

function PANEL:DrawPlayer()
	local position = LocalPlayer():GetPos()
	local x, y = self:ToScreen(position.x, position.y)
	local pulse = RealTime() % 1.5 / 1.5
	local accent = ix.config.Get("color")

	surface.DrawCircle(x, y, 8 + pulse * 20, accent.r, accent.g, accent.b, 255 * (1 - pulse))
	DrawMarker(x, y, math.rad(LocalPlayer():EyeAngles().y), 10, accent)
end

-- Small crosses at the corners of the sectors, and their names on the sides
function PANEL:DrawSectors(bRulers)
	local map = PLUGIN.map
	local left, top, right, bottom = self:GetView()
	local every = 1

	while (SECTOR * every * self.zoom < 48) do
		every = every * 2
	end

	local size = SECTOR * every
	local startX, startY = self:ToWorld(left, top)
	local endX, endY = self:ToWorld(right, bottom)
	local firstX, lastX = math.floor((startX - map.left) / size), math.floor((endX - map.left) / size)
	local firstY, lastY = math.floor((map.top - startY) / size), math.floor((map.top - endY) / size)

	if (!bRulers) then
		surface.SetDrawColor(225, 228, 220, 45)

		for column = firstX, lastX do
			for row = firstY, lastY do
				local x, y = self:ToScreen(map.left + column * size, map.top - row * size)

				surface.DrawRect(x - 5, y, 11, 1)
				surface.DrawRect(x, y - 5, 1, 11)
			end
		end

		return
	end

	surface.SetDrawColor(Schema.ui.line)

	for column = firstX, lastX do
		local x = self:ToScreen(map.left + column * size, 0)
		local middle = self:ToScreen(map.left + (column + 0.5) * size, 0)
		local letter = GetSectorLetter(column * every)

		if (x >= left and x <= right) then
			surface.DrawRect(x, top - 8, 1, 8)
		end

		if (letter and middle > left + 8 and middle < right - 8) then
			draw.SimpleText(letter, "ixSignalisSmall", middle, top - RULER / 2, Schema.ui.line, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	surface.SetDrawColor(Schema.ui.line)

	for row = firstY, lastY do
		local _, y = self:ToScreen(0, map.top - row * size)
		local _, middle = self:ToScreen(0, map.top - (row + 0.5) * size)

		if (y >= top and y <= bottom) then
			surface.DrawRect(left - 8, y, 8, 1)
		end

		if (row >= 0 and middle > top + 8 and middle < bottom - 8) then
			draw.SimpleText(row * every + 1, "ixSignalisSmall", left / 2, middle, Schema.ui.line, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end

-- A floor seen from the side like on the elevators of the game, with the shaft that goes through all of them
function PANEL:DrawFloorButton(index, info, width, height, bHovered)
	local color = info.color or Schema.ui.white
	local bActive = self.floor == index
	local rows = math.floor(height * 0.4 / SLAB_STEP)
	local slabWidth = math.floor(height * 0.9)
	local left, top = 14, math.floor((height - rows * SLAB_STEP) / 2)
	local shaft = left + math.floor((slabWidth + rows * SLAB_STEP) / 2)

	if (bActive or bHovered) then
		Schema.ui.DrawFill(0, 2, width, height - 4, color, 8, bActive and 0.3 or 0.12)
	end

	surface.SetDrawColor(Schema.ui.line)
	surface.DrawRect(shaft - 4, index == 1 and height / 2 or 0, 1, index == #PLUGIN.map.floors and height / 2 or height)
	surface.DrawRect(shaft + 4, index == 1 and height / 2 or 0, 1, index == #PLUGIN.map.floors and height / 2 or height)

	for row = 0, rows - 1 do
		local x, y = left + (rows - 1 - row) * SLAB_STEP, top + row * SLAB_STEP

		surface.SetDrawColor((bActive or row == 0 or row == rows - 1) and color or Schema.ui.black)
		surface.DrawRect(x, y, slabWidth, SLAB_STEP)
		surface.SetDrawColor(color)
		surface.DrawRect(x, y, SLAB_STEP, SLAB_STEP)
		surface.DrawRect(x + slabWidth - SLAB_STEP, y, SLAB_STEP, SLAB_STEP)
	end

	-- where the player is
	if (self.playerFloor == index) then
		DrawMarker(shaft, height / 2 - 2, -math.pi / 2, 7, ix.config.Get("color"))
	end

	draw.SimpleText(info.name:utf8upper(), "ixSignalisTitle", left + slabWidth + rows * SLAB_STEP + 8, height / 2,
		bActive and Schema.ui.white or color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

-- What everything on the map means, under the list of floors
function PANEL:DrawLegend(height)
	local x = self.list:GetX()
	local y = height - 16 - 5 * 22

	-- small screens and maps with many floors don't have the space
	if (y < self.listBottom + 8) then return end

	for i, phrase in ipairs({"You", "Door", "Locked", "Steps", "Solid"}) do
		local middle = y + (i - 1) * 22 + 11

		if (phrase == "You") then
			DrawMarker(x + 14, middle, math.pi / 2, 7, ix.config.Get("color"))
		elseif (phrase == "Door" or phrase == "Locked") then
			DrawDoor(x + 2, middle - 3, 24, 6, phrase == "Door" and color_door or Schema.ui.white, phrase == "Locked")
		elseif (phrase == "Steps") then
			surface.SetDrawColor(color_detail)

			for step = 0, 6 do
				surface.DrawRect(x + 2 + step * 4, middle - 6, 1, 12)
			end
		else
			surface.SetDrawColor(color_detail)
			surface.DrawRect(x + 2, middle - 6, 24, 12)
			surface.SetDrawColor(color_solid)
			surface.DrawRect(x + 3, middle - 5, 22, 10)
		end

		draw.SimpleText(L("facilityMapLegend" .. phrase):utf8upper(), "ixSignalisSmall", x + 38, middle, Schema.ui.line,
			TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

-- The room under the cursor or the one the player is in, and how big everything is
function PANEL:DrawFooter(room, height)
	local _, _, right, top = self:GetView()
	local y = top + 8
	local details = {}

	if (room) then
		draw.SimpleText((self.names[room] or L("facilityMapUnknown")):utf8upper(), "ixSignalisTitle", 16, y, ix.config.Get("color"),
			TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		local sector = PLUGIN:GetSector(room.x, room.y)

		if (sector) then
			details[1] = L("facilityMapSector", sector)
		end

		details[#details + 1] = L("facilityMapSize", math.Round((room.maxX - room.minX) / METER), math.Round((room.maxY - room.minY) / METER))
		details[#details + 1] = L("facilityMapDoors", room.doors)
	end

	draw.SimpleText(table.concat(details, "  /  "):utf8upper(), "ixSignalisSmall", 16, height - 38, Schema.ui.white,
		TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	draw.SimpleText(L("facilityMapControls"), "ixSignalisSmall", 16, height - 14, Schema.ui.line, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

	-- the longest round number of meters that fits
	local meters = 1

	for _, length in ipairs({2, 5, 10, 20, 50, 100, 200, 500}) do
		if (length * METER * self.zoom <= 180) then
			meters = length
		end
	end

	local width = math.Round(meters * METER * self.zoom)

	surface.SetDrawColor(Schema.ui.white)
	surface.DrawRect(right - width, y + 22, width, 2)
	surface.DrawRect(right - width, y + 16, 2, 8)
	surface.DrawRect(right - math.floor(width / 2), y + 18, 1, 6)
	surface.DrawRect(right - 2, y + 16, 2, 8)
	draw.SimpleText(L("facilityMapMeters", meters):utf8upper(), "ixSignalisSmall", right, y + 12, Schema.ui.white,
		TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
end

function PANEL:Paint(width, height)
	local accent = ix.config.Get("color")

	if (!self.bReady) then
		Schema.ui.DrawBox(0, 0, width, height, Schema.ui.black, accent, 0, 0.95)

		local text = PLUGIN.bFailed and L("facilityMapFailed") or L("facilityMapLoading") .. ("."):rep(math.floor(RealTime() * 2) % 4)

		draw.SimpleText(text, "ixSignalisTitle", width / 2, height / 2, accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return
	end

	local map = PLUGIN.map
	local left, top, right, bottom = self:GetView()

	self.hovered = nil

	if (self:IsHovered()) then
		local x, y = self:CursorPos()

		if (x >= left and x < right and y >= top and y < bottom) then
			self.hovered = PLUGIN:FindRoom(self.floor, self:ToWorld(x, y))
		end
	end

	-- only what can be seen
	local rooms = {}
	local startX, startY = self:ToWorld(left, top)
	local endX, endY = self:ToWorld(right, bottom)

	for _, room in ipairs(map.rooms) do
		if (room.floor == self.floor and room.maxX > startX and room.minX < endX and room.maxY > endY and room.minY < startY) then
			rooms[#rooms + 1] = room
		end
	end

	self:DrawRock(width, height)

	-- the rock doesn't touch the walls
	surface.SetDrawColor(Schema.ui.black)

	for _, room in ipairs(rooms) do
		self:DrawRects(room.rects, 7)
	end

	for _, room in ipairs(rooms) do
		self:DrawRoom(room)
	end

	self:DrawSectors()
	self:DrawDoors()

	for _, room in ipairs(rooms) do
		self:DrawName(room)
	end

	local room = self.hovered or self.floor == self.playerFloor and self.playerRoom

	if (room) then
		self:DrawSelector(room)
	end

	if (self.floor == self.playerFloor) then
		self:DrawPlayer()
	end

	Schema.ui.DrawScanlines(left, top, right - left, bottom - top, 40)

	-- these cover what goes over the edge of the map
	surface.SetDrawColor(Schema.ui.black)
	surface.DrawRect(0, 0, width, top)
	surface.DrawRect(0, top, left, height - top)
	surface.DrawRect(right, top, width - right, height - top)
	surface.DrawRect(left, bottom, right - left, height - bottom)

	Schema.ui.DrawOutline(left, top, right - left, bottom - top, Schema.ui.line, 0)

	self:DrawSectors(true)
	self:DrawLegend(height)
	self:DrawFooter(room, height)

	Schema.ui.DrawHeader(width, self.header, L("facilityMap") .. " - " .. map.floors[self.floor].name, accent)
	Schema.ui.DrawOutline(0, 0, width, height, accent, 0)
end

vgui.Register("ixFacilityMap", PANEL, "EditablePanel")

function PLUGIN:CreateMenuButtons(tabs)
	if (!ix.config.Get("facilityMapEnabled", true)) then return end

	tabs["facilityMap"] = function(container)
		container:Add("ixFacilityMap")
	end
end
