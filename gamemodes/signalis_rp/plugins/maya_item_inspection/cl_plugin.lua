local PLUGIN = PLUGIN

local FOV = 30
local RADIUS = 20 -- every item is scaled to this, small ones would be too close to the camera
local DISTANCE = RADIUS * 1.25 / math.sin(math.rad(FOV / 2))
local TURN_SPEED = 25 -- degrees per second, until someone turns it themselves
local DRAG_SPEED = 0.4
local ZOOM_MIN, ZOOM_MAX = 0.45, 1.4
local LETTER_TIME = 0.025
local SOUND_LETTERS = 3 -- there's a sound for every few letters
local FADE_TIME = 0.25
local WORLD_DISTANCE = 160 * 160

local OPEN_SOUND = "eternalis/signalis_ui/page_turn.wav"
local LETTER_SOUND = "eternalis/ui/voice_text.wav"

local PANEL = {}

function PANEL:Init()
	if (IsValid(ix.gui.inspection)) then
		ix.gui.inspection:Remove()
	end

	ix.gui.inspection = self

	self:SetSize(ScrW(), ScrH())
	self:SetAlpha(0)
	self:AlphaTo(255, FADE_TIME)
	self:MakePopup()

	self.model = self:Add("DModelPanel")
	self.model:SetFOV(FOV)
	self.model:SetMouseInputEnabled(false)
	self.model:SetLookAt(vector_origin)
	self.model:SetAmbientLight(Color(70, 66, 68))
	self.model:SetDirectionalLight(BOX_TOP, Color(190, 185, 180))
	self.model:SetDirectionalLight(BOX_FRONT, Color(150, 145, 140))
	self.model:SetDirectionalLight(BOX_RIGHT, Color(70, 30, 28))
	self.model.LayoutEntity = function(_, entity)
		self:UpdateModel(entity)
	end

	self.pitch, self.yaw, self.zoom = 12, 0, 1
	self.letters, self.length = 0, 0
	self.lines = {}
	self.start = RealTime() + FADE_TIME

	surface.PlaySound(OPEN_SOUND)
end

function PANEL:SetItem(item, entity)
	self.world = entity or nil

	-- items in the world only have what's in their entity
	local data = item.data

	if (entity) then
		item.data = entity:GetNetVar("data", {})
		item.entity = entity
	end

	self.name = (item.GetName and item:GetName() or L(item.name)):utf8upper()

	local lines = {item:GetDescription() or ""}
	hook.Run("GetItemInspectionText", item, lines)

	self.model:SetModel(item:GetModel() or "models/props_junk/popcan01a.mdl")

	local model = self.model:GetEntity()

	if (IsValid(model)) then
		local bodygroups = item:GetBodygroups()
		local material = item:GetMaterial(entity or nil)

		model:SetSkin(item:GetSkin())

		if (isstring(bodygroups)) then
			model:SetBodyGroups(bodygroups)
		end

		if (material) then
			model:SetMaterial(material)
		end

		local mins, maxs = model:GetModelBounds()

		local size = maxs - mins
		local scale = RADIUS / math.max(size:Length() / 2, 0.1)

		model:SetModelScale(scale)
		self.center = (mins + maxs) / 2 * scale

		-- The biggest side first, a card that's seen from its edge isn't much to look at
		self.yaw = size.x > size.y and 90 or 0

		if (size.z < math.min(size.x, size.y) * 0.35) then
			self.pitch = 65
		end
	end

	if (entity) then
		item.data = data
		item.entity = nil
	end

	self.text = table.concat(lines, "\n\n")
	self:InvalidateLayout(true)
end

function PANEL:PerformLayout(width, height)
	local textWidth = math.min(width * 0.5, ix.util.UIScale(900))

	self.textX = (width - textWidth) / 2
	self.textY = height * 0.72

	if (self.text) then
		self.lines = {}
		self.length = 0

		for _, paragraph in ipairs(string.Explode("\n", self.text)) do
			for _, line in ipairs(ix.util.WrapText(paragraph, textWidth, "ixSignalisMedium")) do
				self.lines[#self.lines + 1] = line
				self.length = self.length + line:utf8len()
			end
		end

		-- long texts take some of the space of the item
		surface.SetFont("ixSignalisMedium")
		local _, lineHeight = surface.GetTextSize("A")

		self.textY = math.Clamp(height - 64 - #self.lines * lineHeight, height * 0.35, self.textY)
	end

	local size = self.textY - height * 0.12

	self.model:SetPos((width - size) / 2, height * 0.06)
	self.model:SetSize(size, size)
end

function PANEL:UpdateModel(entity)
	if (!self.center) then return end

	if (!self.dragX and !self.bTurned) then
		self.yaw = self.yaw + RealFrameTime() * TURN_SPEED
	end

	-- first around the item and then towards the camera, it's always turned in the direction of the mouse
	local angles = Angle(0, self.yaw, 0)
	angles:RotateAroundAxis(Vector(0, 1, 0), self.pitch)

	local center = Vector(self.center)
	center:Rotate(angles)

	entity:SetAngles(angles)
	entity:SetPos(-center)

	self.model:SetCamPos(Vector(DISTANCE * self.zoom, 0, 0))
	self.model:SetAlpha(self:GetAlpha())
end

sound.Add({
	name = "inspect_letter",
	channel = CHAN_AUTO,
	volume = 0.8,
	level = 80,
	pitch = {100},
	sound = LETTER_SOUND
})

function PANEL:Think()
	-- someone could have picked it up
	if (self.world != nil and (!IsValid(self.world) or
		self.world:GetPos():DistToSqr(LocalPlayer():GetPos()) > WORLD_DISTANCE) or !LocalPlayer():Alive()) then
		self:Close()
		return
	end

	if (gui.IsGameUIVisible()) then
		gui.HideGameUI()
		self:Close()
		return
	end

	if (self.dragX) then
		if (!input.IsMouseDown(MOUSE_LEFT)) then
			self.dragX = nil
			return
		end

		local x, y = gui.MousePos()

		self.yaw = self.yaw + (x - self.dragX) * DRAG_SPEED
		self.pitch = math.Clamp(self.pitch + (y - self.dragY) * DRAG_SPEED, -90, 90)
		self.bTurned = self.bTurned or x != self.dragX or y != self.dragY
		self.dragX, self.dragY = x, y
	end

	local letters = math.Clamp(math.floor((RealTime() - self.start) / LETTER_TIME), 0, self.length)

	if (self.letters < letters and !self.bSkipped) then
		if (math.floor(letters / SOUND_LETTERS) > math.floor(self.letters / SOUND_LETTERS)) then
			--surface.PlaySound(LETTER_SOUND)
            sound.Play("inspect_letter", Entity(1):GetPos(), 75, 100, 0.5, 0)
		end

		self.letters = letters
	end
end

-- Shows all of the text
function PANEL:Skip()
	self.bSkipped = true
	self.letters = self.length
end

function PANEL:Close()
	if (self.bClosing) then return end

	self.bClosing = true
	self:SetMouseInputEnabled(false)
	self:SetKeyboardInputEnabled(false)
	self:AlphaTo(0, FADE_TIME, 0, function()
		self:Remove()
	end)
end

function PANEL:OnMousePressed(code)
	if (code == MOUSE_LEFT) then
		self.dragX, self.dragY = gui.MousePos()
	elseif (code == MOUSE_RIGHT) then
		self:Close()
	end
end

function PANEL:OnMouseWheeled(delta)
	self.zoom = math.Clamp(self.zoom - delta * 0.08, ZOOM_MIN, ZOOM_MAX)
end

function PANEL:OnKeyCodePressed(key)
	if (key == KEY_SPACE and self.letters < self.length) then
		self:Skip()
	elseif (key == KEY_SPACE or key == KEY_E or key == KEY_TAB) then
		self:Close()
	end
end

function PANEL:Paint(width, height)
	local ui = Schema.ui

	surface.SetDrawColor(ui.black.r, ui.black.g, ui.black.b, 245)
	surface.DrawRect(0, 0, width, height)

	ui.DrawCrosses(width, height, ix.util.UIScale(96), 14)

	draw.SimpleText(self.name or "", "ixSignalisTitle", self.textX, self.textY, ix.config.Get("color"), TEXT_ALIGN_LEFT,
		TEXT_ALIGN_BOTTOM)

	surface.SetDrawColor(ui.line)
	surface.DrawRect(self.textX, self.textY + 6, width - self.textX * 2, 1)

	surface.SetFont("ixSignalisMedium")
	local _, lineHeight = surface.GetTextSize("A")

	local y, left = self.textY + 16, self.letters

	for _, line in ipairs(self.lines) do
		if (left <= 0) then break end

		draw.SimpleText(line:utf8sub(1, left), "ixSignalisMedium", self.textX, y, ui.white)

		left = left - line:utf8len()
		y = y + lineHeight
	end

	draw.SimpleText(L("itemInspectControls", input.GetKeyName(KEY_SPACE):upper()), "ixSignalisSmall", width / 2, height - 24,
		ui.line, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
end

-- above the model
function PANEL:PaintOver(width, height)
	Schema.ui.DrawScanlines(0, 0, width, height, 40)
end

vgui.Register("ixItemInspection", PANEL, "EditablePanel")

-- entity is only for items in the world
function PLUGIN:Inspect(item, entity)
	vgui.Create("ixItemInspection"):SetItem(item, entity)
end
