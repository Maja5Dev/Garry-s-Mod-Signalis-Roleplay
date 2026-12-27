local PLUGIN = PLUGIN

local LOADING_TIME = 1.2
local LOADING_STEPS = 24

local SOUND_CLICK = "eternalis/signalis_ui/select.wav"
local SOUND_LOADED = "eternalis/signalis_ui/confirm.wav"

PLUGIN.colors = {
	background = Color(9, 8, 11),
	bar = Color(26, 20, 24),
	text = Color(226, 222, 214),
	hint = Color(140, 134, 130),
	accent = Color(214, 48, 50),
	button = Color(38, 31, 36)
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

-- Set bLeft on the button to align its text to the left, and bActive to highlight it.
function PLUGIN:AddTerminalButton(parent, text, callback)
	local button = parent:Add("DButton")
	button:SetText("")

	surface.SetFont("ixTerminalText")
	local width, height = surface.GetTextSize(text)
	button:SetSize(width + 32, height + 14)

	button.Paint = function(this, w, h)
		local bInvert = this:IsHovered() or this.bActive

		surface.SetDrawColor(bInvert and COLORS.accent or COLORS.button)
		surface.DrawRect(0, 0, w, h)

		draw.SimpleText(text, "ixTerminalText", this.bLeft and 12 or w / 2, h / 2, bInvert and COLORS.background or COLORS.text,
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
		surface.SetDrawColor(COLORS.bar)
		surface.DrawRect(0, 0, w, h)

		if (this:GetValue() == "" and !this:HasFocus()) then
			draw.SimpleText(hint, "ixTerminalText", 4, this:IsMultiline() and 4 or h / 2, COLORS.hint, TEXT_ALIGN_LEFT,
				this:IsMultiline() and TEXT_ALIGN_TOP or TEXT_ALIGN_CENTER)
		end

		this:DrawTextEntryText(COLORS.text, COLORS.accent, COLORS.text)
	end

	return entry
end

local PANEL = {}

function PANEL:Init()
	self:SetSize(ScrW(), ScrH())
	self:MakePopup()

	-- An old 4:3 screen
	local height = math.floor(ScrH() * 0.84)
	local width = math.min(math.floor(height * 4 / 3), ScrW() - 32)

	self.screen = self:Add("Panel")
	self.screen:SetSize(width, height)
	self.screen:Center()
	self.screen.Paint = function(_, w, h)
		surface.SetDrawColor(COLORS.background)
		surface.DrawRect(0, 0, w, h)
	end
	self.screen.PaintOver = function(_, w, h)
		PLUGIN:DrawScanlines(w, h, 60)

		surface.SetDrawColor(COLORS.accent)
		surface.DrawOutlinedRect(0, 0, w, h, 2)
	end

	self.header = self.screen:Add("Panel")
	self.header:Dock(TOP)
	self.header:SetTall(56)
	self.header.Paint = function(_, w, h)
		surface.SetDrawColor(COLORS.bar)
		surface.DrawRect(0, 0, w, h)

		draw.SimpleText(self:GetTitle(), "ixTerminalTitle", 20, h / 2, COLORS.accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(IsValid(self.terminal) and PLUGIN:GetUpper(self.terminal:GetLabel()) or "", "ixTerminalText", w - 20, h / 2,
			COLORS.hint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	self.footer = self.screen:Add("Panel")
	self.footer:Dock(BOTTOM)
	self.footer:DockMargin(20, 0, 20, 16)
	self.footer:SetTall(40)

	PLUGIN:AddTerminalButton(self.footer, L("terminalLogOff"), function()
		self:Remove()
	end):Dock(RIGHT)

	self.eject = PLUGIN:AddTerminalButton(self.footer, L("terminalEject"), function()
		PLUGIN:SendTerminalAction("eject")
	end)
	self.eject:Dock(LEFT)

	self.drive = self.footer:Add("DLabel")
	self.drive:Dock(FILL)
	self.drive:DockMargin(16, 0, 16, 0)
	self.drive:SetFont("ixTerminalText")
	self.drive:SetTextColor(COLORS.hint)

	self.content = self.screen:Add("Panel")
	self.content:Dock(FILL)
	self.content:DockMargin(20, 16, 20, 16)
end

function PANEL:GetTitle()
	return PLUGIN:GetUpper(L(self.program and self.program.name or "terminal"))
end

function PANEL:SetContent()
	self.content:Remove()

	self.content = self.screen:Add("Panel")
	self.content:Dock(FILL)
	self.content:DockMargin(20, 16, 20, 16)

	return self.content
end

function PANEL:SetInfo(info)
	local program = PLUGIN.programs[info.program or ""]
	local item = ix.item.list[info.diskette or ""]

	self.state = info.state

	if (self.bReady and self.diskette == info.diskette) then
		if (program and !self.loadingEnd) then
			program.Update(self.content, info.state, self)
		end

		return
	end

	if (IsValid(self.overlay)) then
		self.overlay:Remove()
	end

	self.bReady = true
	self.diskette = info.diskette
	self.program = program
	self.loadingEnd = nil
	self.eject:SetVisible(item != nil)
	self.drive:SetText(item and L("terminalDrive", item:GetName()) or L("terminalDriveEmpty"))
	self.footer:InvalidateLayout()

	if (program) then
		self:ShowLoading()
	elseif (item) then
		PLUGIN:AddTerminalText(self:SetContent(), L("terminalUnreadable"), COLORS.accent)
	else
		self:ShowDiskettes()
	end
end

function PANEL:ShowLoading()
	local start = RealTime()

	self.loadingEnd = start + LOADING_TIME

	self:SetContent().Paint = function(_, w, h)
		local step = math.min(math.floor((RealTime() - start) / LOADING_TIME * LOADING_STEPS), LOADING_STEPS)

		draw.SimpleText(L("terminalReading"), "ixTerminalText", w / 2, h / 2 - 24, COLORS.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("[" .. string.rep("#", step) .. string.rep(".", LOADING_STEPS - step) .. "]", "ixTerminalText", w / 2,
			h / 2 + 12, COLORS.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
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

local function GetSignature(diskettes)
	local ids = {}

	for i, item in ipairs(diskettes) do
		ids[i] = item.id
	end

	return table.concat(ids, " ")
end

function PANEL:ShowDiskettes()
	local content = self:SetContent()
	local diskettes = GetDiskettes()

	self.signature = GetSignature(diskettes)

	PLUGIN:AddTerminalText(content, L("terminalInsert"), COLORS.accent):DockMargin(0, 0, 0, 12)

	local list = content:Add("DScrollPanel")
	list:Dock(FILL)

	for _, item in ipairs(diskettes) do
		local title = item:GetData("title", "")
		local button = PLUGIN:AddTerminalButton(list, item:GetName() .. (title != "" and ": " .. title or ""), function()
			PLUGIN:SendTerminalAction("insert", item.id)
		end)

		button:Dock(TOP)
		button:DockMargin(0, 0, 0, 4)
		button.bLeft = true
	end

	if (#diskettes == 0) then
		PLUGIN:AddTerminalText(list, L("terminalNoDiskettes"), COLORS.hint)
	end
end

function PANEL:Paint(width, height)
	surface.SetDrawColor(0, 0, 0, 200)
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

	if (self.loadingEnd and self.loadingEnd < RealTime()) then
		self.loadingEnd = nil
		surface.PlaySound(SOUND_LOADED)
		self.program.Build(self:SetContent(), self.state, self)
	end

	-- An ejected diskette takes a moment to show up in the inventory
	if (self.bReady and !self.diskette and (self.nextCheck or 0) < RealTime()) then
		self.nextCheck = RealTime() + 0.25

		if (GetSignature(GetDiskettes()) != self.signature) then
			self:ShowDiskettes()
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
