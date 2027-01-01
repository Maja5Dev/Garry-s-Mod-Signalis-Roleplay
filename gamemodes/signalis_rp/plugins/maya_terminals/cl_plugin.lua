local PLUGIN = PLUGIN

local LOADING_TIME = 1.2
local LOADING_STEPS = 24
local BOOT_LINE_TIME = 0.14
local POWER_ON_TIME = 0.25

local SOUND_CLICK = "eternalis/signalis_ui/select.wav"
local SOUND_BOOT = "eternalis/signalis_ui/radio_switch.wav"
local SOUND_LOADED = "eternalis/signalis_ui/confirm.wav"

PLUGIN.colors = {
	background = Color(9, 8, 11),
	bar = Color(26, 20, 24),
	text = Color(226, 222, 214),
	hint = Color(140, 134, 130),
	accent = Color(214, 48, 50),
	button = Color(38, 31, 36),
	light = Color(92, 78, 86), -- the edges of everything that sticks out of the screen
	dark = Color(4, 3, 5),
	desktop = Color(32, 22, 29),
	grid = Color(44, 30, 38),
	case = Color(52, 49, 50),
	caseLight = Color(82, 78, 78),
	caseDark = Color(24, 22, 23)
}

local COLORS = PLUGIN.colors

local function CreateFonts()
	local settings = {font = "Perfect DOS VGA 437", extended = true, antialias = false, weight = 0}

	settings.size = math.max(ScreenScaleH(8), 16)
	surface.CreateFont("ixTerminalText", settings)

	settings.size = math.max(ScreenScaleH(13), 24)
	surface.CreateFont("ixTerminalTitle", settings)
end

CreateFonts()

function PLUGIN:OnScreenSizeChanged()
	CreateFonts()
end

function PLUGIN:DrawScanlines(width, height, alpha)
	surface.SetDrawColor(0, 0, 0, alpha)

	for y = 0, height, 4 do
		surface.DrawRect(0, y, width, 1)
	end
end

-- A box that sticks out, or is pressed in
function PLUGIN:DrawBevel(x, y, w, h, color, bPressed, light, dark)
	light, dark = light or COLORS.light, dark or COLORS.dark

	surface.SetDrawColor(color)
	surface.DrawRect(x, y, w, h)

	surface.SetDrawColor(bPressed and dark or light)
	surface.DrawRect(x, y, w, 2)
	surface.DrawRect(x, y, 2, h)

	surface.SetDrawColor(bPressed and light or dark)
	surface.DrawRect(x, y + h - 2, w, 2)
	surface.DrawRect(x + w - 2, y, 2, h)
end

local upperTexts = {}

-- For text that is drawn every frame, utf8upper is too slow for that
function PLUGIN:GetUpper(text)
	local upper = upperTexts[text]

	if (!upper) then
		upper = text:utf8upper()
		upperTexts[text] = upper
	end

	return upper
end

-- Goes to the terminal that is open right now
function PLUGIN:SendTerminalAction(action, a, b)
	local window = ix.gui.terminal

	if (!IsValid(window) or !IsValid(window.terminal)) then return end

	net.Start("ixTerminalAction")
		net.WriteEntity(window.terminal)
		net.WriteString(action)
		net.WriteString(tostring(a or ""))
		net.WriteString(tostring(b or ""))
	net.SendToServer()
end

function PLUGIN:AddTerminalText(parent, text, color)
	local label = parent:Add("DLabel")
	label:Dock(TOP)
	label:SetFont("ixTerminalText")
	label:SetTextColor(color or COLORS.text)
	label:SetText(text)
	label:SetWrap(true)
	label:SetAutoStretchVertical(true)

	return label
end

-- Set bLeft on the button to align its text to the left, bActive to highlight it, and icon to one from cl_icons.lua to show
-- it in front of the text.
function PLUGIN:AddTerminalButton(parent, text, callback)
	local button = parent:Add("DButton")
	button:SetText("")

	surface.SetFont("ixTerminalText")
	local width, height = surface.GetTextSize(text)
	button:SetSize(width + 32, height + 14)

	button.Paint = function(this, w, h)
		local bInvert = this:IsHovered() or this.bActive
		local x = this.bLeft and 12 or w / 2

		PLUGIN:DrawBevel(0, 0, w, h, bInvert and COLORS.accent or COLORS.button, this:IsDown() or this.bActive)

		if (this.icon) then
			PLUGIN:DrawTerminalIcon(this.icon, 10, math.floor((h - PLUGIN.iconSize) / 2), 1)
			x = this.bLeft and 34 or x + 11
		end

		draw.SimpleText(text, "ixTerminalText", x, h / 2, bInvert and COLORS.background or COLORS.text,
			this.bLeft and TEXT_ALIGN_LEFT or TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	button.DoClick = function()
		surface.PlaySound(SOUND_CLICK)
		callback()
	end

	return button
end

function PLUGIN:AddTerminalEntry(parent, hint)
	local entry = parent:Add("DTextEntry")
	entry:SetFont("ixTerminalText")

	entry.Paint = function(this, w, h)
		PLUGIN:DrawBevel(0, 0, w, h, COLORS.background, true)

		if (this:GetValue() == "" and !this:HasFocus()) then
			draw.SimpleText(hint, "ixTerminalText", 6, this:IsMultiline() and 6 or h / 2, COLORS.hint, TEXT_ALIGN_LEFT,
				this:IsMultiline() and TEXT_ALIGN_TOP or TEXT_ALIGN_CENTER)
		end

		this:DrawTextEntryText(COLORS.text, COLORS.accent, COLORS.text)
	end

	return entry
end

function PLUGIN:AddTerminalList(parent)
	local list = parent:Add("DScrollPanel")
	local bar = list:GetVBar()

	bar:SetWide(18)
	bar:SetHideButtons(true)
	bar.Paint = function(_, w, h)
		surface.SetDrawColor(COLORS.background)
		surface.DrawRect(4, 0, w - 4, h)
	end
	bar.btnGrip.Paint = function(_, w, h)
		PLUGIN:DrawBevel(4, 0, w - 4, h, COLORS.button)
	end

	return list
end

function PLUGIN:AddTerminalComboBox(parent)
	local box = parent:Add("DComboBox")
	box:SetFont("ixTerminalText")
	box:SetTextColor(COLORS.text)
	box:SetSortItems(false)
	box.DropButton:SetVisible(false)

	box.Paint = function(this, w, h)
		PLUGIN:DrawBevel(0, 0, w, h, COLORS.background, true)
		PLUGIN:DrawBevel(w - h, 2, h - 2, h - 4, this:IsHovered() and COLORS.accent or COLORS.button)
		draw.SimpleText("v", "ixTerminalText", w - h / 2 - 1, h / 2, COLORS.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	return box
end

-- Unlike ix.util.WrapText this also breaks words that are too long on their own. maxLength is in letters, they are all
-- equally wide in this font.
local function WrapLabel(text, maxLength)
	local lines = {}
	local line = ""

	for word in text:gmatch("%S+") do
		while (word:utf8len() > maxLength) do
			if (line != "") then
				lines[#lines + 1] = line
				line = ""
			end

			lines[#lines + 1] = word:utf8sub(1, maxLength)
			word = word:utf8sub(maxLength + 1)
		end

		if (line == "") then
			line = word
		elseif (line:utf8len() + 1 + word:utf8len() <= maxLength) then
			line = line .. " " .. word
		else
			lines[#lines + 1] = line
			line = word
		end
	end

	lines[#lines + 1] = line

	return lines
end

local LABEL_LENGTH = 15

-- A picture on the desktop with a name below it. badge is a smaller picture in its corner.
local ICON = {}

function ICON:Init()
	self:SetText("")
	self.scale = math.max(2, math.floor(ScrH() / 270))
	self.lines = {}
end

function ICON:Setup(icon, text, badge)
	self.icon, self.badge = icon, badge

	local size = PLUGIN.iconSize * self.scale
	local lineTall = draw.GetFontHeight("ixTerminalText")

	surface.SetFont("ixTerminalText")

	local width = math.max(size + 24, surface.GetTextSize(string.rep("W", LABEL_LENGTH)) + 12)

	self.lines = WrapLabel(PLUGIN:GetUpper(text), LABEL_LENGTH)

	-- long labels end in dots
	if (#self.lines > 3) then
		self.lines = {self.lines[1], self.lines[2], self.lines[3] .. "..."}
	end

	self.lineTall = lineTall
	self:SetSize(width, size + 16 + lineTall * 3 + 8)
end

function ICON:Paint(width)
	local size = PLUGIN.iconSize * self.scale
	local x = math.floor((width - size) / 2)
	local bHovered = self:IsHovered()

	PLUGIN:DrawTerminalIcon(self.icon, x, 8, self.scale)

	if (self.badge) then
		local small = math.max(1, math.floor(self.scale / 2))
		local badgeSize = PLUGIN.iconSize * small

		surface.SetDrawColor(COLORS.desktop.r, COLORS.desktop.g, COLORS.desktop.b)
		surface.DrawRect(x + size - badgeSize + 4, 8 + size - badgeSize + 2, badgeSize + 6, badgeSize + 6)
		PLUGIN:DrawTerminalIcon(self.badge, x + size - badgeSize + 7, 8 + size - badgeSize + 5, small)
	end

	for i, line in ipairs(self.lines) do
		local y = size + 16 + (i - 1) * self.lineTall

		if (bHovered) then
			surface.SetFont("ixTerminalText")
			local lineWide = surface.GetTextSize(line)

			surface.SetDrawColor(COLORS.accent)
			surface.DrawRect(math.floor((width - lineWide) / 2) - 4, y, lineWide + 8, self.lineTall)
		end

		draw.SimpleText(line, "ixTerminalText", width / 2, y, bHovered and COLORS.background or COLORS.text,
			TEXT_ALIGN_CENTER)
	end
end

vgui.Register("ixTerminalIcon", ICON, "DButton")

local gradientUp = Material("vgui/gradient-u")
local gradientDown = Material("vgui/gradient-d")
local gradientLeft = Material("vgui/gradient-l")
local gradientRight = Material("vgui/gradient-r")

-- What an old tube does to the picture: lines, dark edges and a bright bar that slowly wanders down
local function DrawTube(width, height)
	PLUGIN:DrawScanlines(width, height, 60)

	local bar = (RealTime() * 0.12 % 1.3 - 0.15) * height

	surface.SetDrawColor(255, 235, 235, 5)
	surface.DrawRect(0, bar, width, height * 0.12)

	local edge = height * 0.12

	surface.SetDrawColor(0, 0, 0, 90)
	surface.SetMaterial(gradientUp)
	surface.DrawTexturedRect(0, 0, width, edge)
	surface.SetMaterial(gradientDown)
	surface.DrawTexturedRect(0, height - edge, width, edge)
	surface.SetMaterial(gradientLeft)
	surface.DrawTexturedRect(0, 0, edge, height)
	surface.SetMaterial(gradientRight)
	surface.DrawTexturedRect(width - edge, 0, edge, height)

	-- the corners of the glass are round
	surface.SetDrawColor(COLORS.caseDark)

	for i, inset in ipairs({14, 9, 6, 4, 3, 2, 1, 1}) do
		local y = (i - 1) * 2

		surface.DrawRect(0, y, inset * 2, 2)
		surface.DrawRect(width - inset * 2, y, inset * 2, 2)
		surface.DrawRect(0, height - y - 2, inset * 2, 2)
		surface.DrawRect(width - inset * 2, height - y - 2, inset * 2, 2)
	end
end

local PANEL = {}

-- Terminals that were already started up since the player joined
local booted = {}

function PANEL:Init()
	self:SetSize(ScrW(), ScrH())
	self:MakePopup()

	self.start = RealTime()

	self:CreateCase()

	self.screen = self.case:Add("Panel")
	self.screen:Dock(FILL)
	self.screen.Paint = function(_, w, h)
		surface.SetDrawColor(COLORS.desktop)
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor(COLORS.grid)

		for x = 32, w, 32 do
			surface.DrawRect(x, 0, 1, h)
		end

		for y = 32, h, 32 do
			surface.DrawRect(0, y, w, 1)
		end
	end
	self.screen.PaintOver = function(_, w, h)
		DrawTube(w, h)

		-- The picture opens up from a line in the middle
		local fraction = (RealTime() - self.start) / POWER_ON_TIME

		if (fraction < 1) then
			local tall = h / 2 * (1 - fraction)

			surface.SetDrawColor(0, 0, 0)
			surface.DrawRect(0, 0, w, tall)
			surface.DrawRect(0, h - tall, w, tall)
			surface.SetDrawColor(255, 240, 240, 255 * (1 - fraction))
			surface.DrawRect(0, tall, w, h - tall * 2)
		end
	end

	self:CreateTaskbar()

	self.desktop = self.screen:Add("Panel")
	self.desktop:Dock(FILL)
	self.desktop:DockMargin(24, 24, 24, 16)
end

-- The monitor itself, with the diskette drive and the power button below the screen
function PANEL:CreateCase()
	-- An old 4:3 screen
	local height = math.floor(ScrH() * 0.92)
	local width = math.min(math.floor((height - 130) * 4 / 3) + 72, ScrW() - 32)

	self.case = self:Add("Panel")
	self.case:SetSize(width, height)
	self.case:Center()
	self.case:DockPadding(36, 32, 36, 14)
	self.case.Paint = function(_, w, h)
		PLUGIN:DrawBevel(0, 0, w, h, COLORS.case, false, COLORS.caseLight, COLORS.caseDark)
		PLUGIN:DrawBevel(20, 18, w - 40, h - 98, COLORS.caseDark, true, COLORS.caseLight, COLORS.dark)
	end

	local front = self.case:Add("Panel")
	front:Dock(BOTTOM)
	front:DockMargin(0, 20, 0, 0)
	front:SetTall(64)

	local power = front:Add("DButton")
	power:Dock(RIGHT)
	power:DockMargin(20, 8, 0, 8)
	power:SetWide(48)
	power:SetText("")
	power.Paint = function(this, w, h)
		PLUGIN:DrawBevel(0, 0, w, h, this:IsHovered() and COLORS.caseLight or COLORS.case, this:IsDown(), COLORS.caseLight,
			COLORS.caseDark)
		surface.SetDrawColor(COLORS.accent)
		surface.DrawRect(w / 2 - 2, 12, 4, h - 24)
	end
	power.DoClick = function()
		self:Remove()
	end

	self.eject = front:Add("DButton")
	self.eject:Dock(RIGHT)
	self.eject:DockMargin(8, 8, 0, 8)
	self.eject:SetText("")
	surface.SetFont("ixTerminalText")
	self.eject:SetWide(surface.GetTextSize(L("terminalEject")) + 28)
	self.eject.Paint = function(this, w, h)
		local bEnabled = self.diskette != nil

		PLUGIN:DrawBevel(0, 0, w, h, bEnabled and this:IsHovered() and COLORS.caseLight or COLORS.case, this:IsDown(),
			COLORS.caseLight, COLORS.caseDark)
		draw.SimpleText(L("terminalEject"), "ixTerminalText", w / 2, h / 2, bEnabled and COLORS.text or COLORS.caseLight,
			TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.eject.DoClick = function()
		self:EjectDiskette()
	end

	self.drive = front:Add("Panel")
	self.drive:Dock(RIGHT)
	self.drive:SetWide(math.floor(width * 0.4))
	self.drive.Paint = function(this, w, h)
		self:PaintDrive(this, w, h)
	end
	self.drive.OnMousePressed = function(_, key)
		if (key == MOUSE_LEFT) then
			self:EjectDiskette()
		end
	end

	-- Diskettes can be dragged into it
	self.drive:Receiver("ixTerminalDiskette", function(_, panels, bDropped)
		if (bDropped and panels[1] and panels[1].itemID) then
			PLUGIN:SendTerminalAction("insert", panels[1].itemID)
		end
	end)

	local brand = front:Add("Panel")
	brand:Dock(FILL)
	brand.Paint = function(_, w, h)
		surface.SetDrawColor(COLORS.accent)
		surface.DrawRect(0, h / 2 - 12, 6, 24)
		draw.SimpleText(L("terminalBrand"), "ixTerminalText", 16, h / 2, COLORS.hint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

function PANEL:EjectDiskette()
	if (self.diskette) then
		surface.PlaySound(SOUND_CLICK)
		PLUGIN:SendTerminalAction("eject")
	end
end

function PANEL:PaintDrive(panel, width, height)
	local item = ix.item.list[self.diskette or ""]
	local bTarget = dragndrop.IsDragging() and panel:IsHovered()

	PLUGIN:DrawBevel(0, 4, width, height - 8, COLORS.caseDark, true, COLORS.caseLight, COLORS.dark)

	-- the slot, and the edge of the diskette in it
	surface.SetDrawColor(bTarget and COLORS.accent or COLORS.dark)
	surface.DrawRect(16, 14, width - 56, 14)

	if (item) then
		local bBlue = PLUGIN:GetDisketteIcon(item) == "disketteBlue"

		surface.SetDrawColor(bBlue and 62 or 214, bBlue and 104 or 48, bBlue and 170 or 50)
		surface.DrawRect(24, 17, width - 72, 8)
	end

	-- the light is on while it's reading
	local bLit = self.loadingEnd and RealTime() % 0.16 < 0.1

	surface.SetDrawColor(bLit and 120 or 30, bLit and 230 or 50, bLit and 120 or 34)
	surface.DrawRect(width - 28, 16, 12, 10)

	local text = item and L("terminalDrive", item:GetName()) or L(self.diskette and "terminalDriveError" or "terminalDriveEmpty")

	draw.SimpleText(text, "ixTerminalText", 16, height - 20, self.diskette and COLORS.text or COLORS.hint,
		TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function PANEL:CreateTaskbar()
	self.taskbar = self.screen:Add("Panel")
	self.taskbar:Dock(BOTTOM)
	self.taskbar:DockPadding(18, 6, 18, 6)
	self.taskbar:SetTall(draw.GetFontHeight("ixTerminalText") + 28)
	self.taskbar.Paint = function(_, w, h)
		PLUGIN:DrawBevel(0, 0, w, h + 2, COLORS.bar)
	end

	PLUGIN:AddTerminalButton(self.taskbar, L("terminalLogOff"), function()
		self:Remove()
	end):Dock(LEFT)

	local info = self.taskbar:Add("Panel")
	info:Dock(FILL)
	info.Paint = function(_, w, h)
		local label = IsValid(self.terminal) and PLUGIN:GetUpper(self.terminal:GetLabel()) or ""

		draw.SimpleText(label .. "   " .. os.date("%H:%M"), "ixTerminalText", w - 6, h / 2, COLORS.hint, TEXT_ALIGN_RIGHT,
			TEXT_ALIGN_CENTER)
	end
end

-- The button of the running program, which opens and closes its window
function PANEL:UpdateTask()
	if (IsValid(self.task)) then
		self.task:Remove()
	end

	if (!self.program or self.loadingEnd) then return end

	local text = PLUGIN:GetUpper(L(self.program.name))

	self.task = PLUGIN:AddTerminalButton(self.taskbar, text, function()
		if (IsValid(self.window)) then
			self:CloseWindow()
		else
			self:OpenProgram()
		end
	end)
	self.task.icon = self.program.icon or "program"
	self.task.bActive = IsValid(self.window)
	self.task:SetWide(self.task:GetWide() + 24)
	self.task:Dock(LEFT)
	self.task:DockMargin(8, 0, 0, 0)
end

function PANEL:CloseWindow()
	if (IsValid(self.window)) then
		self.window:Remove()
	end

	-- it only counts as removed in the next frame
	self.window, self.content = nil, nil
	self:UpdateTask()
end

-- Windows cover the desktop, or are as large as width and height in the middle of it. Returns the panel to put things in.
function PANEL:CreateWindow(title, icon, width, height)
	self:CloseWindow()

	local window = self.screen:Add("Panel")
	local barTall = draw.GetFontHeight("ixTerminalText") + 14

	self.window = window

	if (width) then
		window:SetSize(width, height)
		window:SetPos(math.floor((self.screen:GetWide() - width) / 2), math.floor((self.screen:GetTall() - height) / 2))
	else
		window:SetPos(28, 24)
		window:SetSize(self.screen:GetWide() - 56, self.screen:GetTall() - self.taskbar:GetTall() - 40)
	end

	window:DockPadding(4, 4, 4, 4)
	window.Paint = function(_, w, h)
		surface.SetDrawColor(0, 0, 0, 140)
		surface.DrawRect(6, 6, w, h)
		PLUGIN:DrawBevel(0, 0, w, h, COLORS.background)
	end

	local bar = window:Add("Panel")
	bar:Dock(TOP)
	bar:SetTall(barTall)
	bar.Paint = function(_, w, h)
		surface.SetDrawColor(COLORS.accent)
		surface.DrawRect(0, 0, w, h)
		PLUGIN:DrawTerminalIcon(icon, 8, math.floor((h - PLUGIN.iconSize) / 2), 1)
		draw.SimpleText(title, "ixTerminalText", 32, h / 2, COLORS.background, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	window.close = PLUGIN:AddTerminalButton(bar, "X", function()
		self:CloseWindow()
	end)
	window.close:SetWide(barTall)
	window.close:Dock(RIGHT)

	self.content = window:Add("Panel")
	self.content:Dock(FILL)
	self.content:DockMargin(16, 14, 16, 14)

	return self.content
end

function PANEL:OpenProgram()
	if (!self.program) then return end

	local content = self:CreateWindow(PLUGIN:GetUpper(L(self.program.name)), self.program.icon or "program")

	content:InvalidateParent(true)
	self.program.Build(content, self.state, self)
	self:UpdateTask()
end

function PANEL:SetInfo(info)
	self.state = info.state

	if (self.bReady and self.diskette == info.diskette) then
		if (self.program and IsValid(self.content) and !self.loadingEnd) then
			self.program.Update(self.content, info.state, self)
		end

		return
	end

	if (IsValid(self.overlay)) then
		self.overlay:Remove()
	end

	if (!self.bReady) then
		self:StartBoot()
	end

	self.bReady = true
	self.diskette = info.diskette
	self.program = PLUGIN.programs[info.program or ""]
	self.loadingEnd = nil

	self:CloseWindow()

	if (!self.bootEnd) then
		self:ReadDiskette()
	end
end

function PANEL:ReadDiskette()
	if (self.program) then
		self:ShowLoading()
	elseif (self.diskette) then
		local content = self:CreateWindow(L("terminalError"), "warning", self:GetDialogSize())

		PLUGIN:AddTerminalText(content, L("terminalUnreadable"), COLORS.accent)
	end

	self:UpdateDesktop()
end

function PANEL:GetDialogSize()
	return math.floor(self.screen:GetWide() * 0.55), draw.GetFontHeight("ixTerminalText") * 4 + 80
end

function PANEL:StartBoot()
	-- the windows are placed by the size of the screen
	self.case:InvalidateLayout(true)
	self.screen:InvalidateLayout(true)

	if (booted[self.terminal]) then return end

	booted[self.terminal] = true

	local lines = {}

	for i = 1, 6 do
		lines[i] = L("terminalBoot" .. i, i == 5 and self.terminal:GetLabel() or nil)
	end

	local start = RealTime() + POWER_ON_TIME

	self.bootEnd = start + BOOT_LINE_TIME * (#lines + 3)
	surface.PlaySound(SOUND_BOOT)

	self.boot = self.screen:Add("DButton")
	self.boot:SetText("")
	self.boot:SetSize(self.screen:GetSize())
	self.boot:SetCursor("arrow")
	self.boot.Paint = function(_, w, h)
		surface.SetDrawColor(COLORS.background)
		surface.DrawRect(0, 0, w, h)

		local tall = draw.GetFontHeight("ixTerminalText") + 6
		local shown = math.min(math.floor((RealTime() - start) / BOOT_LINE_TIME), #lines)

		for i = 1, shown do
			draw.SimpleText(lines[i], "ixTerminalText", 36, 32 + (i - 1) * tall, i == 1 and COLORS.accent or COLORS.text)
		end

		if (RealTime() % 0.5 < 0.25) then
			surface.SetDrawColor(COLORS.text)
			surface.DrawRect(36, 32 + math.max(shown, 0) * tall + 2, 10, tall - 8)
		end
	end

	-- a click skips it
	self.boot.DoClick = function()
		self.bootEnd = 0
	end
end

function PANEL:ShowLoading()
	local start = RealTime()

	self.loadingEnd = start + LOADING_TIME

	self:CreateWindow(L("terminalReading"), PLUGIN:GetDisketteIcon(ix.item.list[self.diskette]), self:GetDialogSize())
	self.window.close:Remove() -- there is nothing to close yet
	self.content.Paint = function(_, w, h)
		local step = math.min(math.floor((RealTime() - start) / LOADING_TIME * LOADING_STEPS), LOADING_STEPS)
		local barTall = 30
		local y = math.floor((h - barTall) / 2)
		local block = (w - 8) / LOADING_STEPS

		PLUGIN:DrawBevel(0, y, w, barTall, COLORS.desktop, true)
		surface.SetDrawColor(COLORS.accent)

		for i = 0, step - 1 do
			surface.DrawRect(math.floor(4 + i * block) + 1, y + 5, math.floor(block) - 2, barTall - 10)
		end
	end

end

local function GetDiskettes()
	local character = LocalPlayer():GetCharacter()
	local diskettes = {}

	if (character and character:GetInventory()) then
		for _, item in pairs(character:GetInventory():GetItems()) do
			if (item.program and PLUGIN.programs[item.program]) then
				diskettes[#diskettes + 1] = item
			end
		end
	end

	table.sort(diskettes, function(a, b)
		return a.id < b.id
	end)

	return diskettes
end

-- Changes whenever the desktop has to show something else
function PANEL:GetSignature(diskettes)
	local parts = {self.diskette or "", tostring(self.loadingEnd != nil)}

	for _, item in ipairs(diskettes) do
		parts[#parts + 1] = item.id .. item:GetData("title", "")
	end

	return table.concat(parts, " ")
end

-- Diskettes with a program are named after it, the others after what someone wrote on them
local function GetDisketteName(item)
	local title = item:GetData("title", "")

	if (title != "") then
		return title
	end

	return item.program == "data" and item:GetName() or L(PLUGIN.programs[item.program].name)
end

function PANEL:UpdateDesktop()
	local diskettes = GetDiskettes()

	self.signature = self:GetSignature(diskettes)
	self.desktop:Clear()

	local phrase = #diskettes > 0 and "terminalInsert" or "terminalNoDiskettes"

	if (self.loadingEnd) then
		phrase = "terminalReading"
	elseif (self.diskette) then
		phrase = self.program and "terminalRunning" or "terminalUnreadable"
	end

	PLUGIN:AddTerminalText(self.desktop, L(phrase), self.diskette and COLORS.text or COLORS.accent):DockMargin(8, 0, 0, 12)

	local scroll = PLUGIN:AddTerminalList(self.desktop)
	scroll:Dock(FILL)

	local layout = scroll:Add("DIconLayout")
	layout:Dock(TOP)
	layout:SetSpaceX(12)
	layout:SetSpaceY(12)

	-- What is on the diskette in the drive comes first
	if (self.program and !self.loadingEnd) then
		local icon = layout:Add("ixTerminalIcon")
		icon:Setup(self.program.icon or "program", L(self.program.name))
		icon.DoClick = function()
			surface.PlaySound(SOUND_CLICK)
			self:OpenProgram()
		end
	end

	for _, item in ipairs(diskettes) do
		local icon = layout:Add("ixTerminalIcon")
		icon:Setup(PLUGIN:GetDisketteIcon(item), GetDisketteName(item), PLUGIN.programs[item.program].icon)
		icon.itemID = item.id
		icon:Droppable("ixTerminalDiskette")
		icon.DoClick = function()
			surface.PlaySound(SOUND_CLICK)
			PLUGIN:SendTerminalAction("insert", item.id)
		end
	end
end

function PANEL:Paint(width, height)
	surface.SetDrawColor(0, 0, 0, 215)
	surface.DrawRect(0, 0, width, height)
end

-- Not Think, which stops while a camera is on the screen and the window is hidden
function PANEL:Update()
	if (!IsValid(self.terminal)) then
		self:Remove()
		return
	end

	if (gui.IsGameUIVisible() and input.IsKeyDown(KEY_ESCAPE)) then
		gui.HideGameUI()

		if (IsValid(self.overlay)) then
			self.overlay:Remove()
		else
			self:Remove()
		end

		return
	end

	if (self.bootEnd) then
		if (self.bootEnd > RealTime()) then return end

		self.bootEnd = nil
		self.boot:Remove()
		self:ReadDiskette()
	end

	if (self.loadingEnd and self.loadingEnd < RealTime()) then
		self.loadingEnd = nil
		surface.PlaySound(SOUND_LOADED)
		self:OpenProgram()
		self:UpdateDesktop()
	end

	-- An ejected diskette takes a moment to show up in the inventory
	if (self.bReady and (self.nextCheck or 0) < RealTime() and !dragndrop.IsDragging()) then
		self.nextCheck = RealTime() + 0.25

		if (self:GetSignature(GetDiskettes()) != self.signature) then
			self:UpdateDesktop()
		end
	end
end

function PANEL:OnRemove()
	if (IsValid(self.overlay)) then
		self.overlay.window = nil
		self.overlay:Remove()
	end

	if (!IsValid(self.terminal) or self.bClosedByServer) then return end

	net.Start("ixTerminalAction")
		net.WriteEntity(self.terminal)
		net.WriteString("close")
		net.WriteString("")
		net.WriteString("")
	net.SendToServer()
end

vgui.Register("ixTerminal", PANEL, "EditablePanel")

function PLUGIN:Think()
	if (IsValid(ix.gui.terminal)) then
		ix.gui.terminal:Update()
	end
end

-- Nothing of the player's own HUD belongs on the picture of a camera
function PLUGIN:HUDShouldDraw(element)
	local window = ix.gui.terminal

	if (element == "CHudGMod" and IsValid(window) and IsValid(window.overlay)) then
		return false
	end
end

net.Receive("ixTerminalState", function()
	local terminal = net.ReadEntity()
	local info = net.ReadTable()

	if (!IsValid(terminal)) then return end

	local window = ix.gui.terminal

	if (!IsValid(window) or window.terminal != terminal) then
		if (IsValid(window)) then
			window.bClosedByServer = true
			window:Remove()
		end

		window = vgui.Create("ixTerminal")
		window.terminal = terminal
		ix.gui.terminal = window
	end

	window:SetInfo(info)
end)

net.Receive("ixTerminalClose", function()
	if (IsValid(ix.gui.terminal)) then
		ix.gui.terminal.bClosedByServer = true
		ix.gui.terminal:Remove()
	end
end)
