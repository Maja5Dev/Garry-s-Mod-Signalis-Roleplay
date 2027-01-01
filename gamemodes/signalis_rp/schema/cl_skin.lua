
-- The look of Signalis for every Helix menu: near-black boxes with a cut corner, thin white lines, orange-red headers and a
-- grid of small crosses. Everything is drawn here instead of with textures, so clients don't need any new content.
-- This replaces functions of Helix's own skin, the Helix addon itself stays untouched.

local SKIN = derma.GetNamedSkin("helix")

local BLACK = Color(14, 11, 12)
local BOX = Color(20, 18, 19)
local LINE = Color(105, 98, 98)
local WHITE = Color(225, 228, 220)
local TICK = Color(78, 74, 74)

-- shared with the other Signalis looking menus
Schema.ui = Schema.ui or {}

local ui = Schema.ui
ui.black, ui.box, ui.line, ui.white = BLACK, BOX, LINE, WHITE

local STEP = 2 -- size of one "pixel" of the cut corners

-- these run hundreds of times per frame
local drawRect, drawLine = surface.DrawRect, surface.DrawLine
local floor, min = math.floor, math.min

local function setColor(color, alpha)
	surface.SetDrawColor(color.r, color.g, color.b, (color.a or 255) * (alpha or 1))
end

-- a filled box, the bottom right corner is cut off in steps like the item boxes of the game
function ui.DrawFill(x, y, w, h, color, cut, alpha)
	cut = min(cut or 8, floor(h / 2))
	cut = cut - cut % STEP

	setColor(color, alpha)
	drawRect(x, y, w, h - cut)

	for offset = 0, cut - STEP, STEP do
		drawRect(x, y + h - cut + offset, w - offset - STEP, STEP)
	end
end

function ui.DrawOutline(x, y, w, h, color, cut, alpha)
	cut = min(cut or 8, floor(h / 2))
	cut = cut - cut % STEP

	setColor(color, alpha)
	drawRect(x, y, w, 1)
	drawRect(x, y + 1, 1, h - 1)
	drawRect(x + w - 1, y + 1, 1, h - cut - 1)
	drawRect(x + 1, y + h - 1, w - cut - 1, 1)

	for offset = 0, cut - STEP, STEP do
		drawRect(x + w - offset - STEP, y + h - cut + offset, STEP, STEP)
	end
end

function ui.DrawBox(x, y, w, h, fill, line, cut, alpha)
	ui.DrawFill(x, y, w, h, fill, cut, alpha)
	ui.DrawOutline(x, y, w, h, line, cut, alpha)
end

-- the small crosses in the background of the game's menus
function ui.DrawCrosses(w, h, spacing, alpha)
	surface.SetDrawColor(WHITE.r, WHITE.g, WHITE.b, alpha)

	for x = spacing * 0.5, w, spacing do
		for y = spacing * 0.5, h, spacing do
			drawRect(x - 5, y, 11, 1)
			drawRect(x, y - 5, 1, 11)
		end
	end
end

-- the short line in front of menu buttons
function ui.DrawTick(h, color)
	local size = floor(h * 0.42)

	setColor(color)
	drawRect(0, floor((h - size) * 0.5), 5, size)
end

function ui.DrawScanlines(x, y, w, h, alpha)
	surface.SetDrawColor(0, 0, 0, alpha)

	for line = y, y + h, 4 do
		drawRect(x, line, w, 1)
	end
end

-- A filled header with a notch in it, what's behind it can be seen through the notch.
-- right is where the buttons in the header begin, if there are any. The font is chosen by the size if there is none
function ui.DrawHeader(w, h, title, color, right, font)
	right = right or w

	local step = math.max(math.Round(h / 18), 1)
	local band = floor(h / 3)
	local depth = h - band
	local margin = floor(h * 0.39)
	local gap = floor(h * 0.4)
	local notchWidth = depth * 2 + h

	local text = title:utf8upper()

	surface.SetFont(font or "ixSignalisTitle")
	local textWidth = surface.GetTextSize(text)

	-- small windows and bags don't have the space for the big one
	if !font and (h < 30 or textWidth > right - margin - 4) then
		font = "ixSignalisFrame"
		surface.SetFont(font)
		textWidth = surface.GetTextSize(text)
	end

	local notchLeft = floor(math.max(margin + textWidth + gap, w * 0.44))
	local notchRight = floor(min(math.max(w * 0.79, notchLeft + notchWidth), right - gap))

	setColor(color)

	if notchRight - notchLeft >= notchWidth then
		drawRect(0, 0, w, band)

		for y = band, h - 1, step do
			local height = min(step, h - y)
			local slope = h - y - height

			drawRect(0, y, notchLeft + slope, height)
			drawRect(notchRight - slope, y, w - notchRight + slope, height)
		end

		-- the small stripes above it
		setColor(BLACK)

		for i = 0, 4 do
			for row = 0, 3 do
				drawRect(notchLeft + depth + (i * 5 + row) * step, (4 - row) * step, step, step)
			end
		end
	else
		drawRect(0, 0, w, h)
	end

	draw.SimpleText(text, font or "ixSignalisTitle", margin, h * 0.5, BLACK, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

-- Every blur pass copies the whole screen, and Helix does seven of them. What's behind these panels barely shines through,
-- so three are enough. A negative number of passes skips the first, weakest ones.
local function drawBlur(panel, amount, alpha)
	ix.util.DrawBlur(panel, amount, -0.6, alpha)
end

-- the corners of a hexagon with a radius of 1, every hexagon of a ring is turned the same way so they share them
local cornerX, cornerY = {}, {}

local function turnHexagon(angle)
	for i = 1, 6 do
		local rad = math.rad(angle + (i - 1) * 60)

		cornerX[i], cornerY[i] = math.cos(rad), math.sin(rad)
	end
end

local function drawHexagon(x, y, radius)
	local lastX, lastY = x + cornerX[6] * radius, y + cornerY[6] * radius

	for i = 1, 6 do
		local pointX, pointY = x + cornerX[i] * radius, y + cornerY[i] * radius

		drawLine(lastX, lastY, pointX, pointY)
		lastX, lastY = pointX, pointY
	end
end

-- hexagons inside of hexagons, turning in slow clicks like a combination lock
function ui.DrawSigil(x, y, radius, alpha)
	local time = RealTime() * 0.12

	for ring = 1, 5 do
		local size = radius * (1 - (ring - 1) * 0.17)
		-- rests most of the time and then turns quickly
		local turn = math.floor(time + ring * 0.2) + math.ease.InOutCubic((time + ring * 0.2) % 1)
		local angle = turn * 60 * (ring % 2 == 0 and -1 or 1) + (ring % 2) * 30

		surface.SetDrawColor(WHITE.r, WHITE.g, WHITE.b, alpha * (ring == 1 and 0.3 or 1 - ring * 0.12))
		turnHexagon(angle)
		drawHexagon(x, y, size)

		if ring % 2 == 1 then
			-- six smaller ones around the middle, they share a corner
			for i = 1, 6 do
				drawHexagon(x + cornerX[i] * size * 0.5, y + cornerY[i] * size * 0.5, size * 0.5)
			end
		end
	end
end

-- colours

SKIN.Colours.Info = Color(95, 150, 160)
SKIN.Colours.Success = Color(120, 150, 85)
SKIN.Colours.Error = Color(200, 32, 38)
SKIN.Colours.Warning = Color(222, 150, 30)
SKIN.Colours.DarkerBackground = Color(8, 6, 7, 190)
SKIN.Colours.SegmentedProgress.Bar = Color(120, 150, 85)

-- headers are always filled with the main colour, so their text is dark
SKIN.Colours.Window.TitleActive = BLACK
SKIN.Colours.Window.TitleInactive = BLACK

-- the second one is only used to measure the header
SKIN.fontCategory = "ixSignalisTitle"
SKIN.fontCategoryBlur = "ixSignalisTitle"

-- windows

local HEADER = 24

function SKIN:PaintFrame(panel, w, h)
	w, h = panel:GetSize()

	-- with SetBackgroundBlur the whole screen is already blurred
	if !panel.bNoBackgroundBlur and !panel.m_bBackgroundBlur then
		drawBlur(panel, 6)
	end

	ui.DrawFill(0, 0, w, h, BLACK, 10, 0.93)

	if panel:GetTitle() != "" or panel.btnClose:IsVisible() then
		local color = ix.config.Get("color")

		if panel.bHighlighted then
			color = Color(Lerp(0.12, color.r, 255), Lerp(0.12, color.g, 255), Lerp(0.12, color.b, 255))
		end

		-- the label of the title isn't drawn anymore, see FRAME:Init
		panel.bHeaderTitle = true
		ui.DrawHeader(w, panel.headerHeight or HEADER, panel:GetTitle(), color, panel.btnClose:IsVisible() and panel.btnClose:GetX())
	end

	ui.DrawOutline(0, 0, w, h, ix.config.Get("color"), 10)
end

-- not see-through, so there's nothing to blur
function SKIN:PaintBaseFrame(panel, w, h)
	ui.DrawBox(0, 0, w, h, BLACK, ix.config.Get("color"), 10)
end

-- the grey close button of the terminals
function SKIN:PaintWindowCloseButton(panel, w, h)
	if !panel.m_bBackground then return end

	local size = 16
	local x, y = math.floor((w - size) / 2), math.floor((h - size) / 2)
	local bDown = panel.Depressed or panel:IsSelected()

	surface.SetDrawColor(0, 0, 0)
	surface.DrawRect(x - 1, y - 1, size + 2, size + 2)

	local shade = panel:GetDisabled() and 90 or panel.Hovered and 225 or 160
	surface.SetDrawColor(shade, shade, shade)
	surface.DrawRect(x, y, size, size)

	surface.SetDrawColor(255, 255, 255, bDown and 0 or 255)
	surface.DrawRect(x, y, size, 1)
	surface.DrawRect(x, y, 1, size)

	surface.SetDrawColor(0, 0, 0)

	for i = 0, 3 do
		surface.DrawRect(x + 4 + i * 2, y + 4 + i * 2, 2, 2)
		surface.DrawRect(x + 10 - i * 2, y + 4 + i * 2, 2, 2)
	end
end

function SKIN:PaintPanel(panel, w, h)
	if !panel.m_bBackground then return end

	w, h = panel:GetSize()

	ui.DrawBox(0, 0, w, h, panel.m_bgColor or BOX, LINE, 6, panel.m_bgColor and 1 or 0.6)
end

function SKIN:PaintButton(panel, w, h)
	if !panel.m_bBackground then return end

	w, h = panel:GetSize()

	-- the headers of lists have dark text
	if IsValid(panel:GetParent()) and panel:GetParent():GetName() == "DListView_Column" then
		setColor(WHITE)
		surface.DrawRect(0, 0, w, h)

		if !panel:GetTextColor() then
			panel:SetTextColor(BLACK)
		end

		return
	end

	local color = ix.config.Get("color")

	if panel:GetDisabled() then
		ui.DrawBox(0, 0, w, h, BLACK, LINE, 6, 0.4)
	elseif panel.Depressed or panel:IsSelected() or panel:GetToggle() then
		ui.DrawBox(0, 0, w, h, Color(color.r * 0.6, color.g * 0.6, color.b * 0.6), WHITE, 6)
	elseif panel.Hovered then
		ui.DrawBox(0, 0, w, h, color, WHITE, 6)
	else
		ui.DrawBox(0, 0, w, h, BLACK, LINE, 6)
	end
end

-- the bar behind names, selected tabs and the like
function SKIN:DrawImportantBackground(x, y, w, h, color)
	ui.DrawFill(x, y, w, h, color or Color(30, 30, 30, 200), 8)
end

function SKIN:PaintCategoryPanel(panel, text, color)
	text = text or ""
	color = color or ix.config.Get("color")

	surface.SetFont(self.fontCategory)

	local textHeight = select(2, surface.GetTextSize(text)) + 6
	local w, h = panel:GetSize()

	ui.DrawFill(0, 0, w, h, BLACK, 10, 0.75)

	setColor(color)
	surface.DrawRect(0, 0, w, textHeight)

	surface.SetTextColor(BLACK)
	surface.SetTextPos(12, 3)
	surface.DrawText(text)

	ui.DrawOutline(0, 0, w, h, color, 10)

	return 1, textHeight, 1, 1
end

function SKIN:PaintListRow(panel, w, h)
	surface.SetDrawColor(BLACK.r, BLACK.g, BLACK.b, 200)
	surface.DrawRect(0, 0, w, h)
	setColor(LINE, 0.5)
	surface.DrawRect(0, h - 1, w, 1)
end

function SKIN:PaintSettingsRowBackground(panel, w, h)
	if panel:GetBackgroundIndex() == 0 then
		surface.SetDrawColor(BOX.r, BOX.g, BOX.b, 140)
		surface.DrawRect(0, 0, w, h)
	end

	if panel:GetShowReset() then
		surface.SetDrawColor(self.Colours.Warning)
		surface.DrawRect(0, 0, 3, h)
	end
end

function SKIN:PaintHelixSlider(panel, w, h)
	ui.DrawBox(0, 0, w, h, BLACK, LINE, 0)

	surface.SetDrawColor(ix.config.Get("color"))
	surface.DrawRect(2, 2, panel:GetVisualFraction() * (w - 4), h - 4)
end

function SKIN:PaintScrollBarGrip(panel, w, h)
	local parent = panel:GetParent()
	local up, down = parent.btnUp:GetTall(), parent.btnDown:GetTall()

	DisableClipping(true)
		setColor(panel.Hovered and ix.config.Get("color") or LINE)
		surface.DrawRect(w * 0.5 - 2, -up, 4, h + up + down)
	DisableClipping(false)
end

function SKIN:PaintMenu(panel, w, h)
	ui.DrawBox(0, 0, w, h, BLACK, LINE, 6)
end

function SKIN:PaintMenuOption(panel, w, h)
	if panel.m_bBackground and (panel.Hovered or panel.Highlight) then
		setColor(ix.config.Get("color"))
		surface.DrawRect(1, 0, w - 2, h)
	end

	-- on the right, Helix doesn't leave any space in front of the text
	if panel:GetChecked() then
		setColor(WHITE)
		surface.DrawRect(w - 14, floor(h * 0.5) - 3, 6, 6)
	end
end

function SKIN:PaintMenuSpacer(panel, w, h)
	setColor(LINE)
	surface.DrawRect(0, 0, w, h)
end

function SKIN:PaintPlaceholderPanel(panel, w, h, barWidth)
	surface.SetDrawColor(BLACK.r, BLACK.g, BLACK.b, 200)
	surface.DrawRect(0, 0, w, h)

	surface.SetTexture(-1)
	surface.SetDrawColor(45, 42, 42, 120)

	local size = math.max(w, h)

	for i = 0, size / 8 do
		surface.DrawTexturedRectRotated(i * 16, i * 16, 6, size * 3, -45)
	end
end

-- the standard controls of the game, their own textures are light grey and don't fit in any of these windows

local HOVER = Color(160, 152, 152)

-- arrows are made of lines, so they are as blocky as the cut corners
local function drawArrow(x, y, size, direction, color)
	setColor(color)

	for i = 0, size - 1 do
		local length = (size - i) * 2 - 1

		if direction == "down" or direction == "up" then
			drawRect(x - size + i + 1, y + (direction == "down" and i or -i), length, 1)
		else
			drawRect(x + (direction == "right" and i or -i), y - size + i + 1, 1, length)
		end
	end
end

-- the same box for everything you can type in, tick or open
local function drawInput(x, y, w, h, bEnabled, bActive, bHovered)
	ui.DrawBox(x, y, w, h, BLACK, bEnabled and (bActive and ix.config.Get("color") or bHovered and WHITE) or LINE, 0, bEnabled and 1 or 0.4)
end

SKIN.Colours.Button.Disabled = LINE

-- "dark" labels are meant for light backgrounds, there are none left
SKIN.Colours.Label.Dark = WHITE
SKIN.Colours.Label.Bright = color_white
SKIN.Colours.Label.Highlight = SKIN.Colours.Warning
SKIN.Colours.TooltipText = WHITE

SKIN.Colours.Tab.Active.Normal = BLACK
SKIN.Colours.Tab.Active.Hover = BLACK
SKIN.Colours.Tab.Active.Down = BLACK
SKIN.Colours.Tab.Active.Disabled = BLACK
SKIN.Colours.Tab.Inactive.Normal = HOVER
SKIN.Colours.Tab.Inactive.Hover = WHITE
SKIN.Colours.Tab.Inactive.Down = WHITE
SKIN.Colours.Tab.Inactive.Disabled = LINE

SKIN.Colours.Tree.Lines = LINE
SKIN.Colours.Tree.Normal = WHITE
SKIN.Colours.Tree.Hover = SKIN.Colours.Warning
SKIN.Colours.Tree.Selected = color_white

SKIN.Colours.Category.Header = BLACK
SKIN.Colours.Category.Header_Closed = WHITE

for _, key in ipairs({"Line", "LineAlt"}) do
	local colors = SKIN.Colours.Category[key]

	colors.Text = WHITE
	colors.Text_Hover = color_white
	colors.Text_Selected = color_white
	colors.Text_Disabled = LINE
end

function SKIN:PaintTextEntry(panel, w, h)
	local bBackground = panel.m_bBackground

	if bBackground then
		drawInput(0, 0, w, h, panel:IsEnabled(), panel:HasFocus(), panel.Hovered)
	end

	-- without a background it's drawn on something else, like the white rows of the property editor
	local color = panel.m_colText or bBackground and WHITE or panel:GetTextColor()
	local highlight = panel.m_colHighlight or ix.config.Get("color")
	local cursor = panel.m_colCursor or color
	local placeholder = panel:GetPlaceholderText()

	if placeholder and placeholder:Trim() != "" and panel:GetText() == "" then
		if placeholder:StartsWith("#") then
			placeholder = placeholder:sub(2)
		end

		-- the only way to draw it where the real text would be, Garry's Mod does the same
		panel:SetText(language.GetPhrase(placeholder))
		panel:DrawTextEntryText(panel:GetPlaceholderColor(), highlight, cursor)
		panel:SetText("")

		return
	end

	panel:DrawTextEntryText(color, highlight, cursor)
end

function SKIN:PaintCheckBox(panel, w, h)
	local bEnabled = panel:IsEnabled()

	drawInput(0, 0, w, h, bEnabled, false, panel.Hovered)

	if panel:GetChecked() then
		setColor(bEnabled and ix.config.Get("color") or LINE)
		drawRect(3, 3, w - 6, h - 6)
	end
end

SKIN.PaintRadioButton = SKIN.PaintCheckBox

function SKIN:PaintComboBox(panel, w, h)
	local parent = panel:GetParent()

	-- the rows of the settings already are boxes
	if IsValid(parent) and parent.GetShowReset then return end

	drawInput(0, 0, w, h, panel:IsEnabled(), panel:IsMenuOpen(), panel.Hovered)
end

function SKIN:PaintNumberUp(panel, w, h)
	drawArrow(floor(w * 0.5), floor(h * 0.5) + 1, 3, "up", panel.Hovered and WHITE or LINE)
end

function SKIN:PaintNumberDown(panel, w, h)
	drawArrow(floor(w * 0.5), floor(h * 0.5) - 1, 3, "down", panel.Hovered and WHITE or LINE)
end

function SKIN:PaintNumSlider(panel, w, h)
	local y = floor(h * 0.5) - 1
	local notches = panel:GetNotches()

	setColor(LINE)
	drawRect(8, y, w - 16, 2)

	if notches and notches > 0 then
		local space = math.max((w - 16) / notches, 4)

		for x = 8, w - 8, space do
			drawRect(x, y + 5, 1, 4)
		end
	end

	setColor(panel:IsEnabled() and ix.config.Get("color") or LINE)
	drawRect(8, y, (w - 16) * math.Clamp(panel:GetSlideX() or 0, 0, 1), 2)
end

function SKIN:PaintSliderKnob(panel, w, h)
	local x = floor(w * 0.5) - 3

	if !panel:IsEnabled() then
		ui.DrawBox(x, 0, 7, h, BLACK, LINE, 0)
	else
		ui.DrawBox(x, 0, 7, h, (panel.Depressed or panel.Hovered) and ix.config.Get("color") or BLACK, WHITE, 0)
	end
end

function SKIN:PaintProgress(panel, w, h)
	ui.DrawBox(0, 0, w, h, BLACK, LINE, 0)

	setColor(ix.config.Get("color"))
	drawRect(2, 2, (w - 4) * math.Clamp(panel:GetFraction() or 0, 0, 1), h - 4)
end

function SKIN:PaintButtonLeft(panel, w, h)
	if !panel.m_bBackground then return end

	drawInput(0, 0, w, h, panel:IsEnabled(), panel.Depressed, panel.Hovered)
	drawArrow(floor(w * 0.5) + 1, floor(h * 0.5), 4, "left", WHITE)
end

function SKIN:PaintButtonRight(panel, w, h)
	if !panel.m_bBackground then return end

	drawInput(0, 0, w, h, panel:IsEnabled(), panel.Depressed, panel.Hovered)
	drawArrow(floor(w * 0.5) - 1, floor(h * 0.5), 4, "right", WHITE)
end

function SKIN:PaintListView(panel, w, h)
	if !panel.m_bBackground then return end

	ui.DrawBox(0, 0, w, h, BLACK, LINE, 0, 0.9)
end

function SKIN:PaintListBox(panel, w, h)
	ui.DrawBox(0, 0, w, h, BLACK, LINE, 0, 0.9)
end

function SKIN:PaintListViewLine(panel, w, h)
	if panel:IsSelected() or panel:IsLineSelected() then
		setColor(ix.config.Get("color"), 0.7)
	elseif panel.Hovered then
		setColor(ix.config.Get("color"), 0.25)
	elseif panel.m_bAlt then
		setColor(BOX)
	else
		return
	end

	drawRect(1, 0, w - 2, h)
end

function SKIN:PaintSelection(panel, w, h)
	setColor(ix.config.Get("color"), 0.7)
	drawRect(0, 0, w, h)
end

function SKIN:PaintPropertySheet(panel, w, h)
	local tab = panel:GetActiveTab()
	-- the active tab reaches 8 pixels into the page
	local offset = IsValid(tab) and tab:GetTall() - 8 or 0

	ui.DrawBox(0, offset, w, h - offset, BLACK, LINE, 8, 0.9)
end

function SKIN:PaintTab(panel, w, h)
	if panel:IsActive() then
		return self:PaintActiveTab(panel, w, h)
	end

	ui.DrawBox(0, 0, w - 2, h, BLACK, panel.Hovered and WHITE or LINE, 0)
end

function SKIN:PaintActiveTab(panel, w, h)
	setColor(ix.config.Get("color"))
	drawRect(0, 0, w - 2, h - 8)
end

function SKIN:PaintTree(panel, w, h)
	if !panel.m_bBackground then return end

	ui.DrawBox(0, 0, w, h, BLACK, LINE, 0, 0.9)
end

function SKIN:PaintTreeNodeButton(panel, w, h)
	if !panel.m_bSelected then return end

	setColor(ix.config.Get("color"), 0.7)
	drawRect(38, 0, panel:GetTextSize() + 6, h)
end

function SKIN:PaintExpandButton(panel, w, h)
	ui.DrawBox(0, 0, w, h, BLACK, panel.Hovered and WHITE or LINE, 0)

	local x, y = floor(w * 0.5), floor(h * 0.5)

	setColor(WHITE)
	drawRect(x - 2, y, 5, 1)

	if !panel:GetExpanded() then
		drawRect(x, y - 2, 1, 5)
	end
end

function SKIN:PaintCategoryList(panel, w, h)
	ui.DrawBox(0, 0, w, h, BLACK, LINE, 0, 0.9)
end

function SKIN:PaintCollapsibleCategory(panel, w, h)
	local header = panel:GetHeaderHeight()

	if h <= header then
		ui.DrawBox(0, 0, w, h, BLACK, LINE, 0)

		-- says that there's something in it
		if !panel:GetExpanded() then
			drawArrow(w - 12, floor(h * 0.5) - 1, 4, "down", WHITE)
		end

		return
	end

	ui.DrawBox(0, 0, w, h, BOX, LINE, 0, 0.9)
	setColor(ix.config.Get("color"))
	drawRect(0, 0, w, header)
end

function SKIN:PaintCategoryButton(panel, w, h)
	if panel.Depressed or panel.m_bSelected then
		setColor(ix.config.Get("color"), 0.7)
	elseif panel.Hovered and panel:IsEnabled() then
		setColor(ix.config.Get("color"), 0.25)
	elseif panel.AltLine then
		setColor(BLACK)
	else
		return
	end

	drawRect(0, 0, w, h)
end

-- a short text above a list, the colour says what kind of message it is
function SKIN:PaintNoticeBackground(panel, w, h, color)
	ui.DrawBox(0, 0, w, h, BLACK, LINE, 8, 0.85)
	setColor(color or self.Colours.Info)
	drawRect(0, 0, 3, h)
end

-- one entry of a list, the bar on the left is optional
function ui.DrawRow(w, h, color, bHovered)
	ui.DrawBox(0, 0, w, h, BLACK, bHovered and WHITE or LINE, 8, bHovered and 0.95 or 0.7)

	if color then
		setColor(color)
		drawRect(0, 0, 3, h)
	end
end

-- PaintFrame draws the title itself, the label is only needed by windows that are painted in another way
local FRAME = vgui.GetControlTable("DFrame")

FRAME.ixFrameInit = FRAME.ixFrameInit or FRAME.Init

function FRAME:Init()
	FRAME.ixFrameInit(self)

	self.lblTitle:SetFont("ixSignalisFrame")
	self.lblTitle.Paint = function()
		return self.bHeaderTitle
	end
end

-- tooltips

function SKIN:PaintTooltipBackground(panel, w, h)
	ui.DrawBox(0, 0, w, h, BLACK, WHITE, 8, 0.95)
end

SKIN.PaintEntityInfoBackground = SKIN.PaintTooltipBackground
SKIN.PaintTooltip = SKIN.PaintTooltipBackground

function SKIN:PaintTooltipMinimalBackground(panel, w, h)
	ui.DrawFill(0, 0, w, h, BLACK, 6, 0.75 * panel.fraction)
	surface.SetDrawColor(LINE.r, LINE.g, LINE.b, 255 * panel.fraction)
	surface.DrawRect(0, 0, w, 1)
end

-- the name of the area you walk into, the line follows the text while it's typed out
function SKIN:PaintAreaEntry(panel, w, h)
	local color = panel:GetBackgroundColor() or ix.config.Get("color")
	local typed = math.Clamp(panel.character / math.max(panel.text:utf8len(), 1), 0, 1)

	surface.SetDrawColor(BLACK.r, BLACK.g, BLACK.b, 90 + panel:GetBackgroundAlpha() * 0.5)
	surface.DrawRect(0, 0, w * 0.5, h)
	surface.SetDrawColor(color.r, color.g, color.b, 255)
	surface.DrawRect(0, 0, 3, h)
	setColor(LINE)
	surface.DrawRect(3, h - 1, (w * 0.5 - 3) * typed, 1)
end

-- the steps when creating a character

function SKIN:PaintSegmentedProgressBackground(panel, w, h)
	surface.SetDrawColor(BLACK.r, BLACK.g, BLACK.b, 200)
	surface.DrawRect(0, 0, w, h)
end

function SKIN:PaintSegmentedProgress(panel, w, h)
	local font = panel:GetFont() or self.fontSegmentedProgress
	local segments = panel:GetSegments()
	local size = w / #segments
	local filled = panel:GetFraction() * w

	surface.SetDrawColor(panel:GetBarColor() or ix.config.Get("color"))
	surface.DrawRect(0, 0, filled, h)

	for i, text in ipairs(segments) do
		local x = (i - 1) * size

		if i > 1 then
			setColor(LINE)
			surface.DrawRect(x, 0, 1, h)
		end

		-- the ones that are still ahead are dimmed
		draw.SimpleText(text, font, x + size * 0.5, h * 0.5, x < filled and color_white or LINE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	setColor(LINE)
	surface.DrawOutlinedRect(0, 0, w, h)
end

-- inventory

local SLOT_FILL = Color(11, 9, 10)
local SLOT_LINE = Color(40, 37, 37)
local ITEM_FILL = Color(27, 25, 26)

function SKIN:PaintInventorySlot(panel, w, h)
	local item = panel.item

	if !IsValid(item) or !item.gridX then
		setColor(SLOT_FILL)
		surface.DrawRect(1, 1, w - 2, h - 2)
		setColor(SLOT_LINE)
		surface.DrawOutlinedRect(1, 1, w - 2, h - 2)

		return
	end

	-- all slots under an item look like one box, so each one only draws the edges that are on the outside
	local bLeft, bTop = panel.gridX == item.gridX, panel.gridY == item.gridY
	local bRight, bBottom = panel.gridX == item.gridX + item.gridW - 1, panel.gridY == item.gridY + item.gridH - 1
	local x, y = bLeft and 1 or 0, bTop and 1 or 0
	local right, bottom = bRight and w - 1 or w, bBottom and h - 1 or h

	setColor(ITEM_FILL)
	surface.DrawRect(x, y, right - x, bottom - y)
	setColor(item:IsHovered() and ix.config.Get("color") or LINE)

	if bLeft then surface.DrawRect(x, y, 1, bottom - y) end
	if bTop then surface.DrawRect(x, y, right - x, 1) end
	if bRight then surface.DrawRect(right - 1, y, 1, bottom - y) end
	if bBottom then surface.DrawRect(x, bottom - 1, right - x, 1) end
end

-- the windows of inventories have a taller header
local INVENTORY = vgui.GetControlTable("ixInventory")

INVENTORY.ixBaseInit = INVENTORY.ixBaseInit or INVENTORY.Init
INVENTORY.ixBaseSetTitle = INVENTORY.ixBaseSetTitle or INVENTORY.SetTitle
INVENTORY.ixBasePerformLayout = INVENTORY.ixBasePerformLayout or INVENTORY.PerformLayout

function INVENTORY:Init()
	self:ixBaseInit()

	self.headerHeight = ix.util.UIScale(36)
	self:DockPadding(5, self.headerHeight + 5, 5, 5)
end

function INVENTORY:SetTitle(text)
	self:ixBaseSetTitle(text and text:utf8upper())
	self:InvalidateLayout()
end

function INVENTORY:PerformLayout(w, h)
	self:ixBasePerformLayout(w, h)

	self.btnClose:SetTall(self.headerHeight)
end

-- the bars in the corner

function SKIN:PaintInfoBarBackground(panel, w, h)
	surface.SetDrawColor(BLACK.r, BLACK.g, BLACK.b, 210)
	surface.DrawRect(0, 0, w, h)
	setColor(LINE, 0.7)
	surface.DrawOutlinedRect(0, 0, w, h)

	panel.bar:PaintManual()

	DisableClipping(true)
		panel.label:PaintManual()
	DisableClipping(false)
end

function SKIN:PaintInfoBar(panel, w, h, color)
	-- the last part of a bar blinks
	local bLow = panel:GetDelta() < 0.2 and panel:GetValue() < 0.2
	local alpha = bLow and RealTime() % 0.8 < 0.4 and 90 or 255

	surface.SetDrawColor(color.r, color.g, color.b, alpha)

	for x = 0, w - 1, 6 do
		surface.DrawRect(x, 0, math.min(4, w - x), h)
	end
end

-- the full screen menus

function SKIN:PaintMenuBackground(panel, w, h, fraction)
	fraction = fraction or 1
	if fraction <= 0 then return end

	drawBlur(panel, fraction * 8, 200)

	surface.SetDrawColor(6, 4, 5, fraction * 225)
	surface.DrawRect(0, 0, w, h)

	ui.DrawCrosses(w, h, math.floor(h / 6), fraction * 85)

	local client = LocalPlayer()
	if !client:GetCharacter() then return end

	-- in the margin below everything else
	local text = ix.config.Get("facilityShortName", "S23") .. " // " .. ix.date.GetFormatted("%H:%M") .. " // "
		.. (client:IsReplika() and "REPLIKA-BETRIEBSSYSTEM" or "PERSONALAKTE")

	draw.SimpleText(text, "ixSignalisSmall", w - ix.util.UIScale(30), h - ix.util.UIScale(6),
		Color(LINE.r, LINE.g, LINE.b, fraction * 255), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
end

function SKIN:PaintCharacterCreateBackground(panel, w, h)
	surface.SetDrawColor(6, 4, 5, 200)
	surface.DrawRect(0, 0, w, h)
	ui.DrawCrosses(w, h, math.floor(h / 6), 40)
end

function SKIN:PaintCharacterLoadBackground(panel, w, h)
	surface.SetDrawColor(6, 4, 5, panel:GetBackgroundFraction() * 200)
	surface.DrawRect(0, 0, w, h)
	ui.DrawCrosses(w, h, math.floor(h / 6), panel:GetBackgroundFraction() * 40)
end

-- chat

function SKIN:PaintChatboxBackground(panel, w, h)
	if panel:GetActive() then
		drawBlur(panel, 6)
		ui.DrawFill(0, 0, w, h, BLACK, 10, 0.85)
	end

	ui.DrawOutline(0, 0, w, h, panel:GetActive() and ix.config.Get("color") or LINE, 10)
end

function SKIN:PaintChatboxTabButton(panel, w, h)
	if panel:GetActive() then
		setColor(ix.config.Get("color"))
	else
		surface.SetDrawColor(BLACK.r, BLACK.g, BLACK.b, 200)
	end

	surface.DrawRect(0, 0, w, h)

	if !panel:GetActive() and panel:GetUnread() then
		surface.SetDrawColor(ColorAlpha(self.Colours.Warning, Lerp(panel.unreadAlpha, 0, 160)))
		surface.DrawRect(0, h - 4, w, 3)
	end

	setColor(LINE)
	surface.DrawRect(w - 1, 0, 1, h)
end

function SKIN:PaintChatboxTabs(panel, w, h)
	surface.SetDrawColor(BLACK.r, BLACK.g, BLACK.b, 160)
	surface.DrawRect(0, 0, w, h)
	setColor(ix.config.Get("color"))
	surface.DrawRect(0, h - 1, w, 1)
end

function SKIN:PaintChatboxEntry(panel, w, h)
	surface.SetDrawColor(BLACK.r, BLACK.g, BLACK.b, 220)
	surface.DrawRect(0, 0, w, h)

	panel:DrawTextEntryText(WHITE, ix.config.Get("color"), WHITE)

	setColor(LINE)
	surface.DrawOutlinedRect(0, 0, w, h)
end

function SKIN:PaintChatboxAutocompleteEntry(panel, w, h)
	if panel.highlightAlpha > 0 then
		surface.SetDrawColor(ColorAlpha(ix.config.Get("color"), panel.highlightAlpha * 160))
		surface.DrawRect(0, 0, w, h)
	end

	setColor(LINE, 0.4)
	surface.DrawRect(0, h - 1, w, 1)
end

function SKIN:DrawChatboxPrefixBox(panel, w, h)
	ui.DrawBox(0, 0, w, h, panel:GetBackgroundColor(), LINE, 4)
end

function SKIN:DrawChatboxPreviewBox(x, y, text, color)
	local textWidth, textHeight = surface.GetTextSize(text)
	local w, h = textWidth + 8, textHeight + 8

	ui.DrawBox(x, y, w, h, color or ix.config.Get("color"), LINE, 4)

	surface.SetTextColor(color_white)
	surface.SetTextPos(x + 4, y + 4)
	surface.DrawText(text)

	return w
end

-- death: a red flash, then the line goes flat

function SKIN:PaintDeathScreenBackground(panel, w, h, progress)
	local fade = math.min(progress / 0.12, 1)
	local red = math.Clamp(1 - progress / 0.3, 0, 1)

	if panel:IsClosing() then
		red = 0
	end

	surface.SetDrawColor(110 * red, 0, 2 * red, 255 * fade)
	surface.DrawRect(0, 0, w, h)

	local alpha = math.Clamp((progress - 0.2) / 0.2, 0, 1)
	if alpha <= 0 then return end

	ui.DrawCrosses(w, h, math.floor(h / 6), alpha * 35)

	-- the last heartbeats run out to the left
	local y = h * 0.62
	local scroll = progress * 6
	local lastX, lastY

	setColor(ix.config.Get("color"), alpha)

	for x = w * 0.25, w * 0.75, 4 do
		local beat = (x / w * 6 + scroll)
		local phase = beat % 1
		local height = 0

		if beat < 4.6 and phase < 0.12 then
			height = math.sin(phase / 0.12 * math.pi * 3) * h * 0.05
		end

		if lastX then
			surface.DrawLine(lastX, lastY, x, y - height)
			surface.DrawLine(lastX, lastY + 1, x, y - height + 1)
		end

		lastX, lastY = x, y - height
	end

	local bReplika = LocalPlayer():IsReplika()

	draw.SimpleText(L(bReplika and "deathVitalsReplika" or "deathVitalsGestalt"), "ixSignalisSmall", w * 0.25, y + h * 0.06,
		Color(WHITE.r, WHITE.g, WHITE.b, 160 * alpha))

	-- only for a moment, right before waking up again
	local promise = math.Clamp((progress - 0.75) / 0.15, 0, 1)
	local character = LocalPlayer():GetCharacter()

	-- from Ariane, so only for Elster
	if promise > 0 and character and character.vars.class == "replika_lstr" then
		draw.SimpleText(L("deathPromise"), "ixSignalisSmall", w * 0.75, y + h * 0.06,
			Color(SKIN.Colours.Error.r, SKIN.Colours.Error.g, SKIN.Colours.Error.b, 255 * promise), TEXT_ALIGN_RIGHT)
	end
end

-- things Helix paints without its skin

-- hovered buttons get a marker on the left
local BUTTON = vgui.GetControlTable("ixMenuButton")

function BUTTON:PaintBackground(w, h)
	local fraction = self.currentBackgroundAlpha / math.max(self.backgroundAlpha, 1)

	if self.tickColor then
		ui.DrawTick(h, self.tickColor)
	end

	if fraction <= 0 then return end

	surface.SetDrawColor(BLACK.r, BLACK.g, BLACK.b, 200 * fraction)
	surface.DrawRect(0, 0, w * fraction, h)
	setColor(ix.config.Get("color"))
	surface.DrawRect(0, 0, 4 * fraction, h)
end

-- tabs and lists where one button is selected, that one is filled and has dark text
local SELECTION = vgui.GetControlTable("ixMenuSelectionButton")

SELECTION.ixBaseSetSelected = SELECTION.ixBaseSetSelected or SELECTION.SetSelected

function SELECTION:PaintBackground(w, h)
	if self.selected then
		setColor(self.backgroundColor)
		surface.DrawRect(0, 0, w, h)

		return
	end

	local fraction = self.currentBackgroundAlpha / math.max(self.backgroundAlpha, 1)

	if fraction > 0 then
		setColor(self.backgroundColor, 0.25 * fraction)
		surface.DrawRect(0, 0, w * fraction, h)
	end

	ui.DrawTick(h, fraction > 0 and self.backgroundColor or TICK)
end

function SELECTION:SetTextColorInternal(color)
	local fill = self.backgroundColor

	-- the colours of some factions are too dark for it
	if self.selected and fill.r * 0.3 + fill.g * 0.59 + fill.b * 0.11 > 70 then
		color = BLACK
	end

	BUTTON.SetTextColorInternal(self, color)
end

function SELECTION:SetSelected(bValue, bSelectedSection)
	self:ixBaseSetSelected(bValue, bSelectedSection)
	self:SetTextColorInternal(self.color or color_white)
end

local NOTICE = vgui.GetControlTable("ixNotice")

function NOTICE:Paint(w, h)
	local x, y = self:LocalToScreen(0, 0)

	if self.outAnimation < 1 then
		render.SetScissorRect(x, y, x + w, y + h * self.outAnimation, true)
	end

	-- it can't get mouse input, so it has to look for the mouse by itself
	local mouseX, mouseY = gui.MousePos()
	local bHovered = mouseX >= x and mouseX <= x + w and mouseY >= y and mouseY <= y + h

	if bHovered != self.bHovered then
		self.bHovered = bHovered

		if bHovered then
			self:OnMouseHover()
		else
			self:OnMouseLeave()
		end
	end

	local color = self.bError and SKIN.Colours.Error or ix.config.Get("color")
	local flash = self.errorAnimation

	ui.DrawBox(0, 0, w, h, Color(Lerp(flash, BLACK.r, color.r), Lerp(flash, BLACK.g, color.g), Lerp(flash, BLACK.b, color.b)), LINE, 6, 0.95)

	setColor(color)
	surface.DrawRect(0, 0, 4, h)
	surface.DrawRect(4, h - 2, (w - 10) * (1 - self.duration), 2)
end

function ix.bar.DrawAction()
	local fraction = 1 - math.TimeFraction(ix.bar.actionStart, ix.bar.actionEnd, CurTime())
	if ix.bar.actionEnd <= CurTime() or fraction <= 0 then return end

	local w, h = math.floor(ScrW() * 0.3), 20
	local x, y = math.floor((ScrW() - w) * 0.5), math.floor(ScrH() * 0.725)
	local color = ix.config.Get("color")

	-- the text sits in a tag on top of the box
	surface.SetFont("ixSignalisMedium")
	local textW, textH = surface.GetTextSize(ix.bar.actionText)

	ui.DrawFill(x, y - textH - 4, textW + 20, textH + 4, color, 6)
	surface.SetTextColor(BLACK)
	surface.SetTextPos(x + 6, y - textH - 2)
	surface.DrawText(ix.bar.actionText)

	ui.DrawBox(x, y, w, h, BLACK, color, 0, 0.95)
	setColor(WHITE)
	surface.DrawRect(x + 4, y + 4, (w - 8) * fraction, h - 8)
end

-- fonts

-- For menus and headers, the size is in pixels at 1080p
local function createMenuFont(name, font, size, weight)
	surface.CreateFont(name, {font = font, size = ix.util.UIScale(size), extended = true, weight = weight or 500})
end

-- Bahnschrift is the same DIN lettering as the signs of the game and comes with Windows. The configs are only the defaults,
-- other fonts picked in the config menu still work.
function Schema:LoadFonts(font, genericFont)
	ix.util.CreateScaledFonts(function()
		-- Helix would create its fonts after this and replace the ones below
		gmod.GetGamemode():LoadFonts(font, genericFont)

		surface.CreateFont("ixSignalisSmall", {font = "Lucida Console", size = 16, extended = true, antialias = false, weight = 800})
		surface.CreateFont("ixSignalisMedium", {font = font, size = 24, extended = true, weight = 600})
	end)

	-- the font configs of Helix, empty ones use the default
	local function getFace(key)
		local face = ix.config.Get(key, "")

		return face != "" and face or font
	end

	createMenuFont("ixMenuButtonFont", getFace("uiFontMenuButton"), 30)
	createMenuFont("ixMenuButtonFontSmall", getFace("uiFontMenuButtonSmall"), 26)
	createMenuFont("ixMenuButtonFontThick", getFace("uiFontMenuButtonThick"), 30, 700)
	createMenuFont("ixMenuButtonLabelFont", getFace("uiFontMenuButtonLabel"), 28)
	createMenuFont("ixMenuButtonHugeFont", getFace("uiFontMenuButtonHuge"), 72)

	-- not scaled, the headers of normal windows are always 24 pixels high
	surface.CreateFont("ixSignalisFrame", {font = font, size = 18, extended = true, weight = 600})

	createMenuFont("ixSignalisTitle", font, 26, 600)
	createMenuFont("ixSignalisUnit", font, 62, 700)

	return true
end

-- the character menu

local function paintGlitch(w, h)
	-- a short tear every few seconds
	local time = RealTime()
	local slot = math.floor(time / 0.09)
	if util.SharedRandom("ixMenuGlitch", 0, 1, slot) > 0.02 then return end

	for i = 1, 6 do
		local y = util.SharedRandom("ixMenuTear" .. i, 0, h, slot)

		setColor(i % 2 == 0 and WHITE or ix.config.Get("color"), 0.25)
		surface.DrawRect(util.SharedRandom("ixMenuTearX" .. i, -w * 0.2, w * 0.8, slot), y, w * 0.4, 2)
	end
end

function Schema:OnCharacterMenuCreated(panel)
	local oldPaint = panel.Paint

	panel.Paint = function(this, w, h)
		oldPaint(this, w, h)

		surface.SetDrawColor(6, 4, 5, 215)
		surface.DrawRect(0, 0, w, h)

		ui.DrawCrosses(w, h, math.floor(h / 6), 50)
		ui.DrawSigil(w * 0.76, h * 0.7, h * 0.24, 70)

		setColor(LINE)
		surface.DrawRect(16, 16, w - 32, 1)
		surface.DrawRect(16, h - 17, w - 32, 1)

		draw.SimpleText(ix.config.Get("facilityShortName", "S23") .. " // " .. self:GetSignalisDate(), "ixSignalisSmall", 18, 22, LINE)
		draw.SimpleText("EUSAN NATION", "ixSignalisSmall", w - 18, 22, LINE, TEXT_ALIGN_RIGHT)

		paintGlitch(w, h)
		ui.DrawScanlines(0, 0, w, h, 60)
	end
end

-- The workshop addon "SIGNALIS Inventory Themed Spawnmenu" forces its own skin on every panel. That skin has none of the Helix
-- fonts and colours, so the character menu would error while it is being created.
hook.Remove("ForceDermaSkin", "skinforcehook")

derma.RefreshSkins()
