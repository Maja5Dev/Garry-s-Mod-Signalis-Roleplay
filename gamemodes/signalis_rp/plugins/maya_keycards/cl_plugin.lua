local PLUGIN = PLUGIN

local DRAW_DISTANCE = 600 * 600
local SCALE = 0.05
local USE_TIME = 1.5 -- how long a reader shows that a card was used

-- the painted screen on the doors of the game, from the middle of the button. Double doors have it a bit lower
local SCREEN_WIDTH, SCREEN_HEIGHT = 11 / SCALE, 4.8 / SCALE
local SCREEN_DOUBLE, SCREEN_SINGLE = 4.9, 6.2

local GLOW = Material("sprites/light_glow02_add")
local RED, GREEN, BLACK = Color(255, 40, 30), Color(60, 255, 90), Color(10, 8, 9)

PLUGIN.used = PLUGIN.used or {}

net.Receive("ixKeycardUse", function()
	PLUGIN.used[net.ReadUInt(16)] = {bFits = net.ReadBool(), time = CurTime()}
end)

function PLUGIN:LoadFonts(font, genericFont)
	surface.CreateFont("ixKeycardReader", {
		font = genericFont,
		size = 36,
		extended = true,
		weight = 800
	})
end

-- The color of the first access in the list
function PLUGIN:GetAccessColor(list)
	for _, info in ipairs(self.access) do
		if (table.HasValue(list, info.id)) then
			return info.color
		end
	end

	return color_white
end

local function GetUsed(reader)
	local used = PLUGIN.used[reader.button]

	if (used and used.time + USE_TIME > CurTime()) then
		return used
	end
end

local function DrawLight(reader, position)
	local used = GetUsed(reader)
	local color = used and (used.bFits and GREEN or RED) or PLUGIN:GetAccessColor(reader.access)

	render.SetMaterial(GLOW)
	render.DrawSprite(position, 4, 4, color)
end

local function DrawScreen(reader, position)
	local angles = reader.normal:Angle()
	angles:RotateAroundAxis(angles:Up(), 90)
	angles:RotateAroundAxis(angles:Forward(), 90)

	position = position + vector_up * (reader.bDouble and SCREEN_DOUBLE or SCREEN_SINGLE)

	local used = GetUsed(reader)
	-- one after the other if there are more
	local index = math.floor(CurTime() / 2) % #reader.access + 1
	local info = PLUGIN.accessByID[reader.access[index]]
	local text, color = L(info.phrase), info.color

	if (used) then
		color = used.bFits and GREEN or RED
		text = used.bFits and "OK" or "---"

		-- blinks when it's the wrong card
		if (!used.bFits and CurTime() % 0.3 > 0.15) then
			text = ""
		end
	end

	local x, y = -SCREEN_WIDTH / 2, -SCREEN_HEIGHT / 2

	cam.Start3D2D(position, angles, SCALE)
		surface.SetDrawColor(BLACK)
		surface.DrawRect(x, y, SCREEN_WIDTH, SCREEN_HEIGHT)
		surface.SetDrawColor(color)
		surface.DrawOutlinedRect(x + 4, y + 4, SCREEN_WIDTH - 8, SCREEN_HEIGHT - 8, 4)

		draw.SimpleText(text:utf8upper(), "ixKeycardReader", 0, 0, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	cam.End3D2D()
end

function PLUGIN:PostDrawTranslucentRenderables(bDepth, bSkybox)
	if (bDepth or bSkybox) then return end

	local eye = EyePos()

	for _, reader in ipairs(GetNetVar("keycardReaders", {})) do
		local parent = Entity(reader.parent)
		if (!IsValid(parent) or parent:IsDormant()) then continue end

		-- it's on the door, so it moves with it
		local position = parent:LocalToWorld(reader.position)
		local direction = eye - position

		if (direction:LengthSqr() > DRAW_DISTANCE or direction:Dot(reader.normal) < 0) then continue end

		if (reader.bElevator) then
			DrawLight(reader, position)
		else
			DrawScreen(reader, position)
		end
	end
end

-- Buttons have no name of their own, so this is what's shown when looking at one
function PLUGIN:PopulateEntityInfo(entity, tooltip)
	for _, reader in ipairs(GetNetVar("keycardReaders", {})) do
		if (reader.button != entity:EntIndex()) then continue end

		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L("keycardReader"))
		name:SetBackgroundColor(self:GetAccessColor(reader.access))
		name:SizeToContents()

		local access = tooltip:AddRow("access")
		access:SetText(L("keycardAccess", self:GetAccessText(reader.access)))
		access:SizeToContents()

		if (self:FindCard(LocalPlayer(), reader.access)) then
			local card = tooltip:AddRow("card")
			card:SetText(L("keycardHave"))
			card:SizeToContents()
		end

		return
	end
end

-- "Access: Staff, Worker", or nil if it isn't a card
function PLUGIN:GetCardText(item)
	local access = self:GetCardAccess(item)

	if (access) then
		return L("keycardAccess", self:GetAccessText(table.GetKeys(access)))
	end
end

function PLUGIN:PopulateItemTooltip(tooltip, item)
	local text = self:GetCardText(item)
	if (!text) then return end

	local row = tooltip:AddRow("access")
	row:SetText(text)
	row:SizeToContents()
end

-- Also in the inspection screen, see maya_item_inspection
function PLUGIN:GetItemInspectionText(item, lines)
	lines[#lines + 1] = self:GetCardText(item)
end

-- Doors on the facility map that need a card have the color of their access
function PLUGIN:GetFacilityMapDoorColor(door, height)
	for _, reader in ipairs(GetNetVar("keycardReaders", {})) do
		local position = reader.door

		if (position and position.z > height and position.z - height < 100 and
			position.x > door.x - 8 and position.x < door.x + door.w + 8 and
			position.y > door.y - 8 and position.y < door.y + door.h + 8) then
			return self:GetAccessColor(reader.access)
		end
	end
end
