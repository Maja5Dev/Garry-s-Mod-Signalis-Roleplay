local PLUGIN = PLUGIN

local CACHE_FOLDER = "helix/facilitymap"
local CACHE_VERSION = 1 -- has to go up when the generator makes something different
local FRAME_TIME = 0.008 -- seconds of every frame that making the map can take
local NAME_OVERLAP = 1.35 -- names can be a bit wider than their room

local color_door = Color(40, 200, 220)
local color_room = Color(38, 33, 35)
local color_outside = Color(20, 20, 24)
local color_outsideLine = Color(65, 65, 70)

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

	self.list = self:Add("Panel")
	self.list:Dock(RIGHT)
	self.list:DockMargin(0, 16, 16, 16)
	self.list:SetWide(ix.util.UIScale(210))
	self.list:SetMouseInputEnabled(true)

	self.names = {}
	self.nextUpdate = 0

	PLUGIN:LoadMap()
end

function PANEL:CreateFloors()
	self.bReady = true

	for i, info in ipairs(PLUGIN.map.floors) do
		local button = self.list:Add("DButton")
		button:Dock(TOP)
		button:DockMargin(0, 0, 0, 4)
		button:SetTall(ix.util.UIScale(36))
		button:SetText("")
		button.DoClick = function()
			self:SetFloor(i)
		end
		button.Paint = function(this, width, height)
			local color = info.color or Schema.ui.white
			local bActive = self.floor == i

			surface.SetDrawColor(color.r, color.g, color.b, bActive and 255 or this:IsHovered() and 90 or 35)
			surface.DrawRect(0, 0, width, height)

			-- where the player is
			if (self.playerFloor == i) then
				surface.SetDrawColor(ix.config.Get("color"))
				surface.DrawRect(0, 0, 4, height)
			end

			draw.SimpleText(info.name:utf8upper(), "ixMenuButtonFontSmall", 12, height / 2, bActive and Schema.ui.black or color,
				TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	for _, room in ipairs(PLUGIN.map.rooms) do
		self.names[room] = PLUGIN:GetRoomName(room)
	end

	self:UpdatePlayer()
	self:SetFloor(self.playerFloor)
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

	local width = math.max(self:GetWide() - self.list:GetWide() - 64, 64)
	local height = math.max(self:GetTall() - 128, 64)

	self.zoom = math.min(width / (maxX - minX), height / (maxY - minY))
	self.minZoom = self.zoom * 0.25
	self.centerX, self.centerY = (minX + maxX) / 2, (minY + maxY) / 2
end

function PANEL:UpdatePlayer()
	local position = LocalPlayer():GetPos()

	self.playerFloor = PLUGIN:GetFloor(PLUGIN.map.floors, position.z)
	self.playerRoom = PLUGIN:FindRoom(self.playerFloor, position.x, position.y)
end

-- The middle of the space next to the list of floors
function PANEL:GetMiddle()
	return (self:GetWide() - self.list:GetWide()) / 2, self:GetTall() / 2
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

function PANEL:DrawRoom(room)
	local color = room.bOutside and color_outside or color_room

	if (room == self.playerRoom) then
		local accent = ix.config.Get("color")
		color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45)
	elseif (room == self.hovered) then
		color = Color(color.r + 22, color.g + 22, color.b + 22)
	end

	surface.SetDrawColor(color)

	for _, rect in ipairs(room.rects) do
		local left, bottom = self:ToScreen(rect[1], rect[2])
		local right, top = self:ToScreen(rect[1] + rect[3], rect[2] + rect[4])

		surface.DrawRect(left, top, right - left, bottom - top)
	end

	surface.SetDrawColor(room.bOutside and color_outsideLine or Schema.ui.white)

	for _, line in ipairs(room.lines) do
		local left, bottom = self:ToScreen(line[1], line[2])
		local right, top = self:ToScreen(line[1] + line[3], line[2] + line[4])

		surface.DrawRect(left, top, right - left + 2, bottom - top + 2)
	end
end

-- Names that don't fit are only shown for the room under the cursor
function PANEL:DrawName(room)
	local name = self.names[room]
	if (!name) then return end

	local lines = {name:utf8upper()}
	local space = (room.maxX - room.minX) * self.zoom * NAME_OVERLAP

	surface.SetFont("ixSignalisSmall")

	if (surface.GetTextSize(lines[1]) > space) then
		lines = lines[1]:Split(" ")
	end

	for _, line in ipairs(lines) do
		if (surface.GetTextSize(line) > space) then return end
	end

	local _, height = surface.GetTextSize("A")
	if (height * #lines > (room.maxY - room.minY) * self.zoom) then return end

	local x, y = self:ToScreen(room.x, room.y)
	local color = (room.name or room == self.playerRoom) and Schema.ui.white or Schema.ui.line

	for i, line in ipairs(lines) do
		draw.SimpleText(line, "ixSignalisSmall", x, y + (i - (#lines + 1) / 2) * height, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

function PANEL:DrawPlayer()
	local position = LocalPlayer():GetPos()
	local yaw = math.rad(LocalPlayer():EyeAngles().y)
	local x, y = self:ToScreen(position.x, position.y)
	local points = {}

	-- clockwise on the screen, the back is notched
	for i, point in ipairs({{12, 0}, {10, -2.5}, {4, math.pi}, {10, 2.5}}) do
		points[i] = {x = x + math.cos(yaw + point[2]) * point[1], y = y - math.sin(yaw + point[2]) * point[1]}
	end

	draw.NoTexture()
	surface.SetDrawColor(ix.config.Get("color"))
	surface.DrawPoly({points[1], points[2], points[3]})
	surface.DrawPoly({points[1], points[3], points[4]})

	local pulse = RealTime() % 1.5 / 1.5
	local accent = ix.config.Get("color")

	surface.DrawCircle(x, y, 8 + pulse * 20, accent.r, accent.g, accent.b, 255 * (1 - pulse))
end

function PANEL:Paint(width, height)
	Schema.ui.DrawBox(0, 0, width, height, Schema.ui.black, Schema.ui.line, 0, 0.95)

	if (!self.bReady) then
		local text = PLUGIN.bFailed and L("facilityMapFailed") or L("facilityMapLoading") .. ("."):rep(math.floor(RealTime() * 2) % 4)

		draw.SimpleText(text, "ixSignalisTitle", width / 2, height / 2, ix.config.Get("color"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return
	end

	local map = PLUGIN.map

	self.hovered = nil

	if (self:IsHovered()) then
		self.hovered = PLUGIN:FindRoom(self.floor, self:ToWorld(self:CursorPos()))
	end

	for _, room in ipairs(map.rooms) do
		if (room.floor == self.floor) then
			self:DrawRoom(room)
		end
	end

	for _, door in ipairs(map.doors) do
		if (door.floor == self.floor) then
			-- other plugins can mark doors, like the ones that need a card
			surface.SetDrawColor(hook.Run("GetFacilityMapDoorColor", door, map.floors[door.floor].z) or color_door)

			local left, bottom = self:ToScreen(door.x, door.y)
			local right, top = self:ToScreen(door.x + door.w, door.y + door.h)

			surface.DrawRect(left - 1, top - 1, math.max(right - left, 2) + 2, math.max(bottom - top, 2) + 2)
		end
	end

	for _, room in ipairs(map.rooms) do
		if (room.floor == self.floor) then
			self:DrawName(room)
		end
	end

	if (self.floor == self.playerFloor) then
		self:DrawPlayer()
	end

	Schema.ui.DrawScanlines(0, 0, width, height, 40)

	-- the room under the cursor, or the one the player is in
	local room = self.hovered or self.floor == self.playerFloor and self.playerRoom
	local unknown = L("facilityMapUnknown")
	local y = height - 16

	draw.SimpleText(L("facilityMapControls"), "ixSignalisSmall", 16, y, Schema.ui.line, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	y = y - 24
	draw.SimpleText(map.floors[self.floor].name:utf8upper(), "ixMenuButtonFontSmall", 16, y, Schema.ui.white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)

	if (room) then
		local _, textHeight = surface.GetTextSize("A")

		draw.SimpleText((self.names[room] or unknown):utf8upper(), "ixSignalisTitle", 16, y - textHeight, ix.config.Get("color"),
			TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	end
end

vgui.Register("ixFacilityMap", PANEL, "EditablePanel")

function PLUGIN:CreateMenuButtons(tabs)
	if (!ix.config.Get("facilityMapEnabled", true)) then return end

	tabs["facilityMap"] = function(container)
		container:Add("ixFacilityMap")
	end
end
