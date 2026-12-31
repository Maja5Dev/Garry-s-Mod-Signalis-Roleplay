local PLUGIN = PLUGIN

PLUGIN.name = "Vitals HUD"
PLUGIN.author = "Maya"
PLUGIN.description = "Shows health, stamina, food, water and rest in a box in the corner, instead of the bars of Helix."
PLUGIN.license = [[meow]]

ix.config.Add("hideBars", false, "Whether or not to hide the box with health, stamina, food and so on.", nil, {
	category = "Appearance"
})

ix.lang.AddTable("english", {
	optVitalsHUD = "Show vitals",
	optdVitalsHUD = "Shows your health, stamina, food, water and rest in the bottom left corner, or above the chat.",

	vitalHealth = "Health",
	vitalArmor = "Armor",
	vitalStamina = "Stamina",
	vitalHunger = "Food",
	vitalThirst = "Water",
	vitalSleepiness = "Rest",
	vitalWarmth = "Warmth"
})

if (SERVER) then return end

ix.option.Add("vitalsHUD", ix.type.bool, true, {
	category = "appearance"
})

-- the box is always visible, so this wouldn't do anything
if (ix.option.stored.alwaysShowBars) then
	ix.option.stored.alwaysShowBars.hidden = function() return true end
end

-- in pixels at 1080p
local WIDTH, MARGIN, PADDING, HEADER = 330, 16, 12, 4
local ROW, BAR = 24, 8
local LABEL_WIDTH, VALUE_WIDTH = 84, 98
local BLOCKS = 20

local LOW = 0.25
local EMPTY_COLOR = Color(40, 37, 37)
local FONT = "HealthStatusScaled3" -- the same as the health statuses on the other side

-- How the bars of Helix and other plugins look in here, others show their own name and percentage. All of them are better
-- when they're full, bInvert turns around the ones that count up.
local STATS = {
	health = {phrase = "vitalHealth", order = 1, bAccent = true, GetText = function()
		local client = LocalPlayer()

		return math.max(client:Health(), 0) .. " / " .. client:GetMaxHealth()
	end},
	armor = {phrase = "vitalArmor", order = 2, bHideEmpty = true},
	stm = {phrase = "vitalStamina", order = 3},
	hunger = {phrase = "vitalHunger", order = 4},
	thirst = {phrase = "vitalThirst", order = 5},
	sleepiness = {phrase = "vitalSleepiness", order = 6, bInvert = true},
	warmth = {phrase = "vitalWarmth", order = 7}
}

local deltas = {}

-- The bars of Helix are still added with ix.bar.Add, but drawn as rows of one box
local function getRows()
	local rows = {}

	for i, info in ipairs(ix.bar.list) do
		local stat = STATS[info.identifier] or {}
		local value, text = info.GetValue()

		-- false when the system behind it is turned off
		if (isnumber(value) and !(stat.bHideEmpty and value <= 0)) then
			value = math.Clamp(stat.bInvert and 1 - value or value, 0, 1)

			local id = info.identifier or info
			deltas[id] = math.Approach(deltas[id] or value, value, FrameTime())

			rows[#rows + 1] = {
				label = (stat.phrase and L(stat.phrase) or info.identifier or ""):utf8upper(),
				text = (stat.GetText and stat.GetText() or isstring(text) and text or math.Round(value * 100) .. "%"):utf8upper(),
				fraction = deltas[id],
				bLow = value < LOW,
				bAccent = stat.bAccent,
				order = stat.order or 100 + i
			}
		end
	end

	table.sort(rows, function(a, b)
		return a.order < b.order
	end)

	return rows
end

-- the bottom left corner. When the chat is there it goes above it, or next to it if there's no space
local function getPosition(w, h)
	local margin = ix.util.UIScale(MARGIN)
	local x, y = margin, ScrH() - h - margin
	local chatbox = ix.gui.chat

	if (IsValid(chatbox)) then
		local chatX, chatY, chatW, chatH = chatbox:GetBounds()

		if (chatX < x + w and chatY < y + h and chatY + chatH > y) then
			if (chatY - h - margin >= margin) then
				y = chatY - h - margin
			else
				x = math.min(chatX + chatW + margin, ScrW() - w - margin)
			end
		end
	end

	return x, y
end

-- blocks like in the bars of the other menus, the last one is only partly filled
local function drawBlocks(x, y, w, h, fraction, color, alpha)
	local gap = ix.util.UIScale(2)
	local size = math.floor((w + gap) / BLOCKS) - gap
	local filled = fraction * BLOCKS

	for i = 0, BLOCKS - 1 do
		local blockX = x + i * (size + gap)
		local part = math.Clamp(filled - i, 0, 1)

		surface.SetDrawColor(EMPTY_COLOR)
		surface.DrawRect(blockX, y, size, h)

		if (part > 0) then
			surface.SetDrawColor(color.r, color.g, color.b, alpha)
			surface.DrawRect(blockX, y, math.ceil(size * part), h)
		end
	end
end

-- Drawn like the health statuses. Helix's panel for the bars isn't used, it doesn't always show up
hook.Add("HUDPaint", "ixVitalsHUD", function()
	local client = LocalPlayer()

	if (!IsValid(client) or !client:GetCharacter() or !client:Alive()) then return end
	if (ix.config.Get("hideBars", false) or !ix.option.Get("vitalsHUD", true)) then return end

	local rows = getRows()

	if (#rows == 0) then return end

	local ui = Schema.ui
	local S = ix.util.UIScale
	local accent = ix.config.Get("color")
	local header, padding, rowHeight = S(HEADER), S(PADDING), S(ROW)
	local w, h = S(WIDTH), header + padding * 2 + #rows * rowHeight
	local x, y = getPosition(w, h)
	local barX = x + padding + S(LABEL_WIDTH)
	local barWidth = x + w - padding - S(VALUE_WIDTH) - barX

	ui.DrawBox(x, y, w, h, ui.black, accent, S(10), 0.9)
	surface.SetDrawColor(accent)
	surface.DrawRect(x, y, w, header)

	for i, row in ipairs(rows) do
		local rowY = y + header + padding + math.floor((i - 0.5) * rowHeight)
		-- health gets a thicker one
		local barHeight = S(row.bAccent and BAR + 4 or BAR)
		local alpha = row.bLow and RealTime() % 0.8 < 0.4 and 90 or 255
		local textColor = row.bLow and accent or ui.white

		draw.SimpleText(row.label, FONT, x + padding, rowY, textColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(row.text, FONT, x + w - padding, rowY, textColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		drawBlocks(barX, rowY - math.floor(barHeight * 0.5), barWidth, barHeight, row.fraction, row.bAccent and accent or textColor, alpha)
	end
end)

-- Helix still creates its panel and adds bars to it, this one doesn't draw anything
local PANEL = {}

function PANEL:Init()
	self:SetVisible(false)
end

function PANEL:AddBar()
	return self
end

function PANEL:RemoveBar()
	for i, info in ipairs(ix.bar.list) do
		info.index = i
	end
end

vgui.Register("ixInfoBarManager", PANEL, "Panel")
