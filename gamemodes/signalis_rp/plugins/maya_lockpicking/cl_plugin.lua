local PLUGIN = PLUGIN

-- Everything is drawn in a space that is this big and then scaled to the screen
local WIDTH, HEIGHT = 960, 720

local PIN_X, PIN_SPACE = 372, 82 -- the first pin on the key and how far the next one is from it
local KEY_Y, KEY_TALL = 96, 62
local KEY_LENGTH = 470 -- how far the key moves until it's all the way in
local LOCK_X = 318
local TOOTH_STEP = 2.6
local SWITCH_Y, SWITCH_WIDE, SWITCH_TALL = 262, 54, 92

local SCREEN_X, SCREEN_Y, SCREEN_WIDE, SCREEN_TALL = 322, 400, 350, 240
local LINE_Y = SCREEN_Y + 128
local SCREEN_PIN_X, SCREEN_PIN_SPACE = SCREEN_X + 55, 80
local PIXELS = 4.2 -- on the ultrasound, for one step of a tooth
local REST = -18 -- where pins are without a key

local BUTTON_X, BUTTON_Y, BUTTON_SIZE = 730, 430, 104

local FADE_TIME = 0.25
local TURN_TIME = 0.9

local SWITCH_SOUND = "eternalis/environment/mechanics/keypad/keypad_tap.wav"
local STOP_SOUND = "eternalis/signalis_ui/no.wav"

local BODY = Color(40, 42, 36)
local BODY_LIGHT = Color(62, 65, 54)
local DARK = Color(18, 19, 17)
local METAL = Color(118, 122, 112)
local BUTTON = Color(150, 156, 128)
local BUTTON_HOVER = Color(186, 192, 160)
local LABEL = Color(200, 204, 184)
local RED = Color(200, 60, 28)
local YELLOW = Color(206, 172, 20)
local YELLOW_DARK = Color(132, 106, 12)
local TOOTH = Color(34, 128, 148)
local TOOTH_ACTIVE = Color(40, 140, 255)

local PANEL = {}

function PANEL:Init()
	if (IsValid(ix.gui.lockpick)) then
		ix.gui.lockpick:Remove()
	end

	ix.gui.lockpick = self

	self:SetSize(ScrW(), ScrH())
	self:SetAlpha(0)
	self:AlphaTo(255, FADE_TIME)
	self:MakePopup()

	self.scale = math.min(ScrH() / HEIGHT, ScrW() / WIDTH) * 0.92
	self.offsetX = (ScrW() - WIDTH * self.scale) / 2
	self.offsetY = (ScrH() - HEIGHT * self.scale) / 2

	self.switches, self.teeth, self.pins = {}, {}, {}

	for i = 1, PLUGIN.pins do
		self.switches[i] = PLUGIN.startStep
		self.pins[i] = REST
	end

	for i = 1, PLUGIN.pins do
		self.teeth[i] = PLUGIN:GetTooth(self.switches, i)
	end

	self.selected = 1
	self.inserted = 0 -- 1 is all the way in
	self.turned = 0
end

function PANEL:SetLock(lock)
	self.lock = lock
end

-- from the screen to the space everything is drawn in
function PANEL:GetCursor()
	local x, y = self:CursorPos()

	return (x - self.offsetX) / self.scale, (y - self.offsetY) / self.scale
end

-- Returns the switch under the cursor and the direction it would go, or true for the button
function PANEL:GetHovered()
	local x, y = self:GetCursor()

	if (x >= BUTTON_X and x < BUTTON_X + BUTTON_SIZE and y >= BUTTON_Y and y < BUTTON_Y + BUTTON_SIZE) then
		return true
	end

	for i = 1, PLUGIN.pins do
		if (math.abs(x - self:GetPinX(i)) <= SWITCH_WIDE / 2 and y >= SWITCH_Y and y < SWITCH_Y + SWITCH_TALL) then
			return i, y < SWITCH_Y + SWITCH_TALL / 2 and 1 or -1
		end
	end
end

function PANEL:GetPinX(i)
	return PIN_X + (i - 1) * PIN_SPACE
end

function PANEL:MoveSwitch(i, amount)
	-- the key can only change its shape outside of the lock
	if (self.bInsert or self.inserted > 0) then
		surface.PlaySound(STOP_SOUND)
		return
	end

	local value = math.Clamp(self.switches[i] + amount, 0, PLUGIN.steps - 1)

	self.selected = i

	if (value == self.switches[i]) then return end

	self.switches[i] = value
	surface.PlaySound(SWITCH_SOUND)
end

function PANEL:PressButton()
	if (self.bFits) then return end

	if (self.bInsert) then
		-- only when it's all the way in, or the server could miss the next try
		if (self.inserted == 1 and self.offsets) then
			self.bInsert = false
			surface.PlaySound(SWITCH_SOUND)
		end

		return
	elseif (self.inserted > 0) then
		return
	end

	self.bInsert = true
	self.offsets = nil
	self.sent = RealTime()
	surface.PlaySound(SWITCH_SOUND)

	net.Start("ixLockpickTry")
		for i = 1, PLUGIN.pins do
			net.WriteUInt(self.switches[i], 3)
		end
	net.SendToServer()
end

function PANEL:SetResult(bFits, offsets)
	self.bFits = bFits
	self.offsets = offsets
end

function PANEL:Think()
	local client = LocalPlayer()

	if (!IsValid(self.lock) or !client:Alive() or (!self.bFits and !PLUGIN:CanPick(client, self.lock))) then
		self:Close()
		return
	end

	if (gui.IsGameUIVisible()) then
		gui.HideGameUI()
		self:Close()
		return
	end

	local time = RealFrameTime()

	-- the server didn't take it, this happens when something changed in the meantime
	if (self.bInsert and !self.offsets and RealTime() - self.sent > 3) then
		self.bInsert = false
	end

	self.inserted = math.Approach(self.inserted, self.bInsert and 1 or 0, time / PLUGIN.insertTime)

	for i = 1, PLUGIN.pins do
		self.teeth[i] = Lerp(1 - math.exp(-14 * time), self.teeth[i], PLUGIN:GetTooth(self.switches, i))

		-- the tip of the key gets to the pins at the front first
		local lifted = math.Clamp(self.inserted * 2 - (PLUGIN.pins - i) * 0.25 - 0.25, 0, 1)

		self.pins[i] = Lerp(1 - math.exp(-20 * time), self.pins[i], Lerp(lifted, REST, self.offsets and self.offsets[i] or REST))
	end

	if (self.bFits and self.inserted == 1) then
		self.turned = math.Approach(self.turned, 1, time / TURN_TIME)

		if (self.turned == 1) then
			self:Close()
		end
	end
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
	if (code == MOUSE_RIGHT) then
		self:Close()
		return
	elseif (code != MOUSE_LEFT) then
		return
	end

	local hovered, direction = self:GetHovered()

	if (hovered == true) then
		self:PressButton()
	elseif (hovered) then
		self:MoveSwitch(hovered, direction)
	end
end

function PANEL:OnMouseWheeled(delta)
	local hovered = self:GetHovered()

	if (isnumber(hovered)) then
		self:MoveSwitch(hovered, delta > 0 and 1 or -1)
	end
end

function PANEL:OnKeyCodePressed(key)
	if (key == KEY_F or key == KEY_ENTER) then
		self:PressButton()
	elseif (key == KEY_UP or key == KEY_W) then
		self:MoveSwitch(self.selected, 1)
	elseif (key == KEY_DOWN or key == KEY_S) then
		self:MoveSwitch(self.selected, -1)
	elseif (key == KEY_LEFT or key == KEY_A) then
		self.selected = math.max(self.selected - 1, 1)
	elseif (key == KEY_RIGHT or key == KEY_D) then
		self.selected = math.min(self.selected + 1, PLUGIN.pins)
	elseif (key == KEY_TAB or key == KEY_E) then
		self:Close()
	end
end

-- Drawing, all of these take positions in the space from above

function PANEL:DrawRect(x, y, width, height, color, alpha)
	local left, top = math.floor(self.offsetX + x * self.scale), math.floor(self.offsetY + y * self.scale)
	local right = math.floor(self.offsetX + (x + width) * self.scale)
	local bottom = math.floor(self.offsetY + (y + height) * self.scale)

	surface.SetDrawColor(color.r, color.g, color.b, alpha or 255)
	surface.DrawRect(left, top, math.max(right - left, 1), math.max(bottom - top, 1))
end

function PANEL:DrawLabel(text, font, x, y, color, alignX)
	draw.SimpleText(text, font, self.offsetX + x * self.scale, self.offsetY + y * self.scale, color, alignX or TEXT_ALIGN_LEFT,
		TEXT_ALIGN_CENTER)
end

-- points have to be clockwise
function PANEL:DrawShape(points, color)
	local shape = {}

	for i, point in ipairs(points) do
		shape[i] = {x = self.offsetX + point[1] * self.scale, y = self.offsetY + point[2] * self.scale}
	end

	draw.NoTexture()
	surface.SetDrawColor(color)
	surface.DrawPoly(shape)
end

function PANEL:DrawRing(x, y, radius, color)
	local points = {}

	for i = 0, 31 do
		local angle = math.rad(i * 11.25)

		points[i + 1] = {x + math.cos(angle) * radius, y + math.sin(angle) * radius}
	end

	self:DrawShape(points, color)
end

function PANEL:SetClip(x, y, width, height)
	local left, top = self.offsetX + x * self.scale, self.offsetY + y * self.scale

	render.SetScissorRect(left, top, left + width * self.scale, top + height * self.scale, true)
end

-- How long the teeth are at a position, they go smoothly from one to the next with a notch at each pin
function PANEL:GetToothLength(x)
	local pin = math.Clamp((x - PIN_X) / PIN_SPACE + 1, 1, PLUGIN.pins)
	local left = math.floor(pin)
	local length = Lerp(pin - left, self.teeth[left], self.teeth[math.min(left + 1, PLUGIN.pins)])
	local notch = math.max(1 - math.abs(pin - math.Round(pin)) * 8, 0)

	return 14 + length * TOOTH_STEP - notch * 8
end

function PANEL:DrawKey(hovered)
	local offset = -self.inserted * KEY_LENGTH
	local left, right = PIN_X - 34, PIN_X + (PLUGIN.pins - 1) * PIN_SPACE + 40

	-- what's inside of the lock can't be seen
	self:SetClip(LOCK_X, 0, WIDTH - LOCK_X, HEIGHT)

	local thick = Lerp(math.abs(math.cos(self.turned * math.pi / 2)), 0.25, 1)
	local middle = KEY_Y + KEY_TALL / 2

	self:DrawRect(left + offset, middle - KEY_TALL / 2 * thick, right - left + 90, KEY_TALL * thick, YELLOW)
	self:DrawRect(left + offset, middle + KEY_TALL / 2 * thick - 14 * thick, right - left + 90, 14 * thick, YELLOW_DARK)

	local active = self.bInsert and 0 or self.selected

	for x = left, right, 4 do
		local pin = (x - PIN_X) / PIN_SPACE + 1
		-- the switch that is used next and everything it moves
		local glow = math.max(1 - math.abs(pin - active) / 1.5, 0)
		local color = Color(Lerp(glow, TOOTH.r, TOOTH_ACTIVE.r), Lerp(glow, TOOTH.g, TOOTH_ACTIVE.g), Lerp(glow, TOOTH.b, TOOTH_ACTIVE.b))

		self:DrawRect(x + offset, middle + KEY_TALL / 2 * thick, 4, self:GetToothLength(x) * thick, color)
	end

	for i = 1, PLUGIN.pins do
		self:DrawRect(self:GetPinX(i) + offset - 9, middle - 8 * thick, 18, (KEY_TALL / 2 + 8) * thick, TOOTH)
	end

	-- the grip
	self:DrawRect(right + offset + 90, KEY_Y - 14, 64, KEY_TALL + 74, YELLOW)

	for i = 0, 3 do
		self:DrawRect(right + offset + 104, KEY_Y + i * 31, 36, 14, DARK)
	end

	render.SetScissorRect(0, 0, 0, 0, false)
end

function PANEL:DrawLock()
	local x, y = 226, KEY_Y + KEY_TALL / 2 + 16

	self:DrawRing(x, y, 96, DARK)
	self:DrawRing(x, y, 88, METAL)
	self:DrawRing(x, y, 74, BODY)
	self:DrawRect(x - 74, y - 9, 148, 18, DARK)
	self:DrawRect(LOCK_X - 26, KEY_Y - 24, 26, KEY_TALL + 112, METAL)
	self:DrawRect(LOCK_X - 6, KEY_Y - 24, 6, KEY_TALL + 112, DARK)
	self:DrawLabel("A", "ixSignalisMedium", x - 118, y + 62, LABEL, TEXT_ALIGN_CENTER)
end

function PANEL:DrawSensor()
	self:DrawRect(66, 300, 180, 340, DARK)
	self:DrawRect(74, 308, 164, 324, BODY)
	self:DrawRect(74, 326, 164, 5, RED)
	self:DrawRect(74, 336, 164, 3, LABEL)
	self:DrawRect(96, 400, 120, 2, RED)
	self:DrawLabel("ARGUS", "ixSignalisMedium", 156, 422, LABEL, TEXT_ALIGN_CENTER)
	self:DrawLabel("ULTRA", "ixSignalisSmall", 156, 450, LABEL, TEXT_ALIGN_CENTER)
	self:DrawLabel("SCHALL", "ixSignalisSmall", 156, 468, LABEL, TEXT_ALIGN_CENTER)
	self:DrawLabel("SENSOR", "ixSignalisSmall", 156, 486, LABEL, TEXT_ALIGN_CENTER)
	self:DrawLabel("5 GHz", "ixSignalisMedium", 156, 514, LABEL, TEXT_ALIGN_CENTER)
	self:DrawRect(96, 534, 120, 2, RED)

	-- the cable to the device
	self:DrawRect(246, 590, 44, 10, DARK)
end

function PANEL:DrawSwitches(hovered, direction)
	self:DrawLabel("PINS", "ixSignalisSmall", 314, SWITCH_Y + SWITCH_TALL / 2, RED, TEXT_ALIGN_CENTER)

	for i = 1, PLUGIN.pins do
		local x = self:GetPinX(i) - SWITCH_WIDE / 2
		local middle = SWITCH_Y + SWITCH_TALL / 2

		self:DrawRect(x - 3, SWITCH_Y - 3, SWITCH_WIDE + 6, SWITCH_TALL + 6, i == self.selected and !self.bInsert and LABEL or DARK)
		self:DrawRect(x, SWITCH_Y, SWITCH_WIDE, SWITCH_TALL / 2, hovered == i and direction == 1 and BUTTON_HOVER or BUTTON)
		self:DrawRect(x, middle, SWITCH_WIDE, SWITCH_TALL / 2, hovered == i and direction == -1 and BUTTON_HOVER or BUTTON)
		self:DrawRect(x, middle - 1, SWITCH_WIDE, 2, DARK)

		x = x + SWITCH_WIDE / 2

		self:DrawShape({{x, SWITCH_Y + 14}, {x + 9, SWITCH_Y + 30}, {x - 9, SWITCH_Y + 30}}, DARK)
		self:DrawShape({{x - 9, middle + 16}, {x + 9, middle + 16}, {x, middle + 32}}, DARK)
	end
end

function PANEL:DrawScreen()
	local right, bottom = SCREEN_X + SCREEN_WIDE, SCREEN_Y + SCREEN_TALL

	self:DrawRect(SCREEN_X - 16, SCREEN_Y - 16, SCREEN_WIDE + 32, SCREEN_TALL + 32, DARK)
	self:SetClip(SCREEN_X, SCREEN_Y, SCREEN_WIDE, SCREEN_TALL)

	-- the housing of the lock is bright, the part that turns is below the line
	self:DrawRect(SCREEN_X, SCREEN_Y, SCREEN_WIDE, SCREEN_TALL, Color(96, 98, 140))
	self:DrawRect(SCREEN_X, SCREEN_Y, SCREEN_WIDE, 34, Color(170, 174, 205))
	self:DrawRect(SCREEN_X, LINE_Y, SCREEN_WIDE, bottom - LINE_Y, Color(52, 52, 84))

	for i = 1, PLUGIN.pins do
		local x = SCREEN_PIN_X + (i - 1) * SCREEN_PIN_SPACE
		-- the sound never comes back exactly the same
		local y = LINE_Y - self.pins[i] * PIXELS + math.Rand(-0.6, 0.6)

		self:DrawRect(x - 17, SCREEN_Y + 20, 34, SCREEN_TALL, Color(26, 24, 52))
		self:DrawRect(x - 11, y + 2, 22, 150, Color(226, 230, 244))
		self:DrawRect(x - 11, y - 72, 22, 70, Color(164, 170, 208))

		-- the spring above it
		for line = y - 78, SCREEN_Y, -7 do
			self:DrawRect(x - 8, line, 16, 2, Color(140, 145, 185))
		end
	end

	self:DrawRect(SCREEN_X, LINE_Y - 1, SCREEN_WIDE, 2, Color(12, 10, 30))

	for _ = 1, 5 do
		self:DrawRect(SCREEN_X, math.Rand(SCREEN_Y, bottom), SCREEN_WIDE, math.Rand(1, 5), Color(190, 195, 255), 22)
	end

	local scan = SCREEN_Y + RealTime() * 90 % SCREEN_TALL
	self:DrawRect(SCREEN_X, scan, SCREEN_WIDE, 14, Color(200, 205, 255), 26)

	render.SetScissorRect(0, 0, 0, 0, false)

	self:DrawLabel("ULTRAUGE SL-4", "ixSignalisSmall", SCREEN_X - 16, bottom + 30, LABEL)
	self:DrawRect(right + 30, bottom + 2, 130, 3, DARK)
	self:DrawRect(right + 30, bottom + 10, 130, 3, DARK)
end

function PANEL:Paint(width, height)
	local hovered, direction = self:GetHovered()

	surface.SetDrawColor(6, 7, 5, 244)
	surface.DrawRect(0, 0, width, height)

	self:DrawLock()

	-- the device
	self:DrawRect(284, 238, 590, 446, DARK)
	self:DrawRect(288, 242, 582, 438, BODY)
	self:DrawRect(288, 242, 582, 4, BODY_LIGHT)
	self:DrawRect(288, 242, 4, 438, RED)

	self:DrawKey(hovered)
	self:DrawSensor()
	self:DrawSwitches(hovered, direction)
	self:DrawScreen()

	self:DrawLabel("FUNKTION", "ixSignalisMedium", BUTTON_X + BUTTON_SIZE / 2, BUTTON_Y - 22, LABEL, TEXT_ALIGN_CENTER)
	self:DrawRect(BUTTON_X - 3, BUTTON_Y - 3, BUTTON_SIZE + 6, BUTTON_SIZE + 6, DARK)
	self:DrawRect(BUTTON_X, BUTTON_Y, BUTTON_SIZE, BUTTON_SIZE, hovered == true and BUTTON_HOVER or BUTTON)
	self:DrawLabel("F", "ixSignalisUnit", BUTTON_X + BUTTON_SIZE / 2, BUTTON_Y + BUTTON_SIZE / 2, DARK, TEXT_ALIGN_CENTER)

	-- red until the key fits
	self:DrawRect(BUTTON_X + 40, BUTTON_Y + 130, 24, 10, self.bFits and self.inserted == 1 and Color(60, 255, 90) or RED)

	draw.SimpleText(L("lockpickHint"), "ixSignalisMedium", width / 2, 20, LABEL, TEXT_ALIGN_CENTER)
	draw.SimpleText(L("lockpickControls"), "ixSignalisSmall", width / 2, height - 14, Schema.ui.line, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
end

function PANEL:PaintOver(width, height)
	Schema.ui.DrawScanlines(0, 0, width, height, 50)
end

vgui.Register("ixLockpick", PANEL, "EditablePanel")

net.Receive("ixLockpickStart", function()
	local lock = net.ReadEntity()

	if (IsValid(lock)) then
		vgui.Create("ixLockpick"):SetLock(lock)
	end
end)

net.Receive("ixLockpickResult", function()
	local bFits = net.ReadBool()
	local offsets = {}

	for i = 1, PLUGIN.pins do
		offsets[i] = net.ReadInt(6)
	end

	if (IsValid(ix.gui.lockpick)) then
		ix.gui.lockpick:SetResult(bFits, offsets)
	end
end)
