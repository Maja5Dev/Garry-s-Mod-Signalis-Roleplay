local PLUGIN = PLUGIN

local TICK_SOUND = "buttons/lightswitch2.wav"
local ENTER_SOUND = "buttons/lever7.wav"
local FAIL_SOUND = "eternalis/signalis_ui/no.wav"
local OPEN_SOUND = "eternalis/signalis_ui/confirm.wav"

local COLOR_RIM = Color(70, 72, 74)
local COLOR_DIAL = Color(18, 18, 20)
local COLOR_KNOB = Color(96, 98, 100)
local COLOR_KNOB_HOVER = Color(130, 132, 134)
local COLOR_MARK = Color(225, 225, 220)
local COLOR_POINTER = Color(204, 53, 0)
local COLOR_DOOR = Color(52, 55, 58)
local COLOR_DOOR_EDGE = Color(24, 25, 27)
local COLOR_LOCKED = Color(200, 38, 19)
local COLOR_UNSET = Color(135, 211, 124)

local DEGREES = 360 / PLUGIN.dialNumbers

-- Every safe in view draws a few circles per frame, so they all share one table of points
local circle, points = {}, {}

for i = 1, 48 do
	local angle = math.rad((i - 1) * 7.5)

	circle[i] = {math.cos(angle), math.sin(angle)}
	points[i] = {x = 0, y = 0}
end

local function DrawCircle(x, y, radius, color)
	for i = 1, 48 do
		local point, unit = points[i], circle[i]

		point.x, point.y = x + unit[1] * radius, y + unit[2] * radius
	end

	draw.NoTexture()
	surface.SetDrawColor(color)
	surface.DrawPoly(points)
end

-- A line from one distance to another from the middle, at an angle that starts at the top and goes clockwise.
local function DrawMark(x, y, from, to, width, angle, color)
	local radians = math.rad(angle)
	local distance = (from + to) / 2

	draw.NoTexture()
	surface.SetDrawColor(color)
	surface.DrawTexturedRectRotated(x + math.sin(radians) * distance, y - math.cos(radians) * distance,
		width, to - from, -angle)
end

-- Turning the dial by some degrees clockwise puts a lower number under the pointer, like on a real safe.
function PLUGIN:DrawDial(x, y, radius, rotation, font, bKnobHovered)
	DrawCircle(x, y, radius, COLOR_RIM)
	DrawCircle(x, y, radius * 0.95, COLOR_DIAL)

	for number = 0, self.dialNumbers - 1 do
		local angle = number * DEGREES + rotation
		local bLong = number % 5 == 0

		DrawMark(x, y, radius * (bLong and 0.82 or 0.87), radius * 0.93, math.max(radius * 0.012, 1), angle, COLOR_MARK)

		if (bLong) then
			local radians = math.rad(angle)

			draw.SimpleText(number, font, x + math.sin(radians) * radius * 0.69, y - math.cos(radians) * radius * 0.69,
				COLOR_MARK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	DrawCircle(x, y, radius * 0.45, bKnobHovered and COLOR_KNOB_HOVER or COLOR_KNOB)

	-- Grooves on the knob so its turning can be seen
	for i = 0, 11 do
		DrawMark(x, y, radius * 0.38, radius * 0.45, math.max(radius * 0.03, 1), i * 30 + rotation, COLOR_DIAL)
	end
end

function PLUGIN:DrawPointer(x, y, size)
	draw.NoTexture()
	surface.SetDrawColor(COLOR_POINTER)
	surface.DrawPoly({
		{x = x - size, y = y - size * 1.5},
		{x = x + size, y = y - size * 1.5},
		{x = x, y = y}
	})
end

-- The door of a safe in the world, drawn around the middle of its front.
function PLUGIN:DrawFront(width, height, bLocked)
	surface.SetDrawColor(COLOR_DOOR_EDGE)
	surface.DrawRect(-width * 0.44, -height * 0.44, width * 0.88, height * 0.88)
	surface.SetDrawColor(COLOR_DOOR)
	surface.DrawRect(-width * 0.42, -height * 0.42, width * 0.84, height * 0.84)

	-- Hinges
	surface.SetDrawColor(COLOR_DOOR_EDGE)
	surface.DrawRect(-width * 0.46, -height * 0.32, width * 0.04, height * 0.14)
	surface.DrawRect(-width * 0.46, height * 0.18, width * 0.04, height * 0.14)

	local radius = width * 0.21
	self:DrawDial(-width * 0.12, 0, radius, 0, "ixSmallFont")
	self:DrawPointer(-width * 0.12, -radius * 1.02, width * 0.02)

	-- Handle
	local handleX = width * 0.26
	DrawCircle(handleX, 0, width * 0.06, COLOR_RIM)
	surface.SetDrawColor(COLOR_KNOB)
	surface.DrawRect(handleX - width * 0.025, -width * 0.02, width * 0.05, height * 0.22)

	DrawCircle(handleX, -height * 0.26, width * 0.018, bLocked and COLOR_LOCKED or COLOR_UNSET)
end

local PANEL = {}

function PANEL:Init()
	self.rotation = 0
	self.number = 0
end

function PANEL:GetNumber()
	return self.number
end

function PANEL:SetRotation(rotation)
	self.rotation = rotation % 360

	local number = math.Round(-self.rotation / DEGREES) % PLUGIN.dialNumbers

	if (number != self.number) then
		self.number = number
		LocalPlayer():EmitSound(TICK_SOUND, 50, 180, 0.2)
	end
end

-- Moves the dial by whole numbers, so it always ends up exactly on one.
function PANEL:Step(amount)
	self:SetRotation(-(self.number + amount) * DEGREES)
end

function PANEL:GetRadius()
	return self:GetTall() / 2 - 14
end

function PANEL:GetCursorOffset()
	local x, y = self:CursorPos()

	return x - self:GetWide() / 2, y - self:GetTall() / 2 - 7
end

function PANEL:IsKnobHovered()
	local x, y = self:GetCursorOffset()

	return self:IsHovered() and !self.dragAngle and math.sqrt(x * x + y * y) < self:GetRadius() * 0.45
end

function PANEL:OnMousePressed(code)
	if (code != MOUSE_LEFT) then return end

	if (self:IsKnobHovered()) then
		self:OnEnter(self.number)
		return
	end

	local x, y = self:GetCursorOffset()
	self.dragAngle = math.deg(math.atan2(y, x))
	self:MouseCapture(true)
end

function PANEL:OnMouseReleased(code)
	if (code != MOUSE_LEFT or !self.dragAngle) then return end

	self.dragAngle = nil
	self:MouseCapture(false)
	self:Step(0)
end

function PANEL:OnCursorMoved()
	if (!self.dragAngle) then return end

	local x, y = self:GetCursorOffset()
	local angle = math.deg(math.atan2(y, x))

	self:SetRotation(self.rotation + math.NormalizeAngle(angle - self.dragAngle))
	self.dragAngle = angle
end

function PANEL:OnMouseWheeled(delta)
	self:Step(delta > 0 and 1 or -1)

	return true
end

function PANEL:OnEnter(number)
end

function PANEL:Paint(width, height)
	local x, y, radius = width / 2, height / 2 + 7, self:GetRadius()

	PLUGIN:DrawDial(x, y, radius, self.rotation, "ixGenericFont", self:IsKnobHovered())
	PLUGIN:DrawPointer(x, y - radius + 2, 9)
	draw.SimpleText(self.number, "ixMediumFont", x, y, COLOR_DIAL, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

vgui.Register("ixSafeDial", PANEL, "Panel")

PANEL = {}

function PANEL:Init()
	self.numbers = {}

	self:SetTitle(L("safe"))
	self:SetSize(380, 610)
	self:Center()
	self:MakePopup()

	self.hint = self:AddText("ixSmallFont", 40)

	self.dial = self:Add("ixSafeDial")
	self.dial:Dock(TOP)
	self.dial:SetTall(320)
	self.dial.OnEnter = function(_, number)
		self:EnterNumber(number)
	end

	self.combination = self:AddText("ixMediumFont", 40)
	self.controls = self:AddText("ixSmallFont", 40)
	self.controls:SetText(L("safeHintControls"))

	-- Docked to the bottom, so the last one added is the highest
	self.clearButton = self:AddButton(function()
		self:ClearNumbers()
	end)
	self.clearButton:SetText(L("safeClear"))

	self.secondButton = self:AddButton(function()
		self:OnSecondButton()
	end)

	self.mainButton = self:AddButton(function()
		self:OnMainButton()
	end)
end

function PANEL:AddText(font, height)
	local label = self:Add("DLabel")
	label:Dock(TOP)
	label:SetTall(height)
	label:SetFont(font)
	label:SetWrap(font == "ixSmallFont")
	label:SetContentAlignment(5)

	return label
end

function PANEL:AddButton(callback)
	local button = self:Add("DButton")
	button:Dock(BOTTOM)
	button:DockMargin(0, 4, 0, 0)
	button:SetTall(32)
	button.DoClick = callback

	return button
end

function PANEL:SetSafe(safe, bSetting)
	self.safe = safe
	self.bHasCombination = safe:GetHasCombination()
	self.bSetting = bSetting
	self:ClearNumbers()
end

function PANEL:ClearNumbers()
	self.numbers = {}
	self:UpdateState()
end

function PANEL:EnterNumber(number)
	if (#self.numbers >= PLUGIN.combinationLength or (!self.bHasCombination and !self.bSetting)) then return end

	self.numbers[#self.numbers + 1] = number
	LocalPlayer():EmitSound(ENTER_SOUND, 50, 130, 0.4)
	self:UpdateState()
end

function PANEL:UpdateState()
	local slots = {}

	for i = 1, PLUGIN.combinationLength do
		slots[i] = self.numbers[i] or "_"
	end

	local bUnset = !self.bHasCombination and !self.bSetting
	local bComplete = #self.numbers == PLUGIN.combinationLength

	self.combination:SetText(bUnset and "" or table.concat(slots, "  -  "))
	self.hint:SetText(L(self.bSetting and "safeHintSetting" or bUnset and "safeHintUnset" or "safeHintLocked"))

	self.mainButton:SetText(L(self.bSetting and "safeSave" or "safeOpen"))
	self.mainButton:SetEnabled(bUnset or bComplete)

	self.secondButton:SetText(L(self.bSetting and "safeRemove" or bUnset and "safeSet" or "safeChange"))
	self.secondButton:SetVisible(!self.bSetting or self.bHasCombination)
	self.secondButton:SetEnabled(self.bSetting or bUnset or bComplete)

	self.clearButton:SetEnabled(#self.numbers > 0)
	self:InvalidateLayout()
end

function PANEL:WriteNumbers()
	for i = 1, PLUGIN.combinationLength do
		net.WriteUInt(self.numbers[i] or 0, 6)
	end
end

function PANEL:SendTry(bChange)
	net.Start("ixSafeTry")
		net.WriteEntity(self.safe)
		net.WriteBool(bChange)
		self:WriteNumbers()
	net.SendToServer()
end

function PANEL:SendSet(bRemove)
	net.Start("ixSafeSet")
		net.WriteEntity(self.safe)
		net.WriteBool(bRemove)

		if (!bRemove) then
			self:WriteNumbers()
		end
	net.SendToServer()
end

function PANEL:OnMainButton()
	if (self.bSetting) then
		self:SendSet(false)
	else
		self:SendTry(false)
	end
end

function PANEL:OnSecondButton()
	if (self.bSetting) then
		self:SendSet(true)
	elseif (self.bHasCombination) then
		self:SendTry(true)
	else
		self:SetSafe(self.safe, true)
	end
end

function PANEL:OnKeyCodePressed(key)
	if (key == KEY_SPACE) then
		self:EnterNumber(self.dial:GetNumber())
	elseif (key == KEY_LEFT or key == KEY_A) then
		self.dial:Step(1)
	elseif (key == KEY_RIGHT or key == KEY_D) then
		self.dial:Step(-1)
	elseif (key == KEY_BACKSPACE) then
		self:ClearNumbers()
	elseif (key == KEY_ENTER and self.mainButton:IsEnabled()) then
		self:OnMainButton()
	end
end

function PANEL:Think()
	self.BaseClass.Think(self)

	if (!IsValid(self.safe) or !LocalPlayer():Alive()) then
		self:Remove()
	end
end

vgui.Register("ixSafeLock", PANEL, "DFrame")

net.Receive("ixSafeOpen", function()
	local safe = net.ReadEntity()
	local bSetting = net.ReadBool()

	if (!IsValid(safe)) then return end

	if (!IsValid(ix.gui.safeLock)) then
		ix.gui.safeLock = vgui.Create("ixSafeLock")
	end

	ix.gui.safeLock:SetSafe(safe, bSetting)
end)

net.Receive("ixSafeResult", function()
	local bSuccess = net.ReadBool()
	local panel = ix.gui.safeLock

	surface.PlaySound(bSuccess and OPEN_SOUND or FAIL_SOUND)

	if (!IsValid(panel)) then return end

	if (bSuccess) then
		panel:Remove()
	else
		panel:ClearNumbers()
	end
end)
