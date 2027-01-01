local PLUGIN = PLUGIN

-- width is a part of the whole row, sort is the index in PLUGIN.sorts
local COLUMNS = {
	{text = "leaderboardRank", width = 0.07},
	{text = "leaderboardName", width = 0.33},
	{text = "level", width = 0.1, sort = 1},
	{text = "leaderboardSurvived", width = 0.2, sort = 2},
	{text = "leaderboardKills", width = 0.1, sort = 3},
	{text = "leaderboardPlayerKills", width = 0.1, sort = 4},
	{text = "leaderboardNpcKills", width = 0.1, sort = 5}
}

local color_dead = Color(130, 125, 125)

local function FormatSurvived(seconds)
	if (seconds < 0) then
		return L("unknown")
	end

	local minutes = math.floor(seconds / 60)
	local hours = math.floor(minutes / 60)
	local days = math.floor(hours / 24)

	if (days > 0) then
		return string.format("%dd %dh", days, hours % 24)
	elseif (hours > 0) then
		return string.format("%dh %dm", hours, minutes % 60)
	end

	return string.format("%dm", minutes)
end

-- Puts one panel in every column, for the header and the rows.
local function LayoutColumns(panels, width, height)
	local x = 0

	for i, column in ipairs(COLUMNS) do
		panels[i]:SetPos(x + 8, 0)
		panels[i]:SetSize(width * column.width - 8, height)

		x = x + width * column.width
	end
end

local PANEL = {}

function PANEL:Init()
	self:Dock(TOP)
	self:DockMargin(0, 0, 0, 2)
	self:SetTall(ix.util.UIScale(36))
	self.labels = {}

	for i = 1, #COLUMNS do
		local label = self:Add("DLabel")
		label:SetFont("ixMenuButtonFontSmall")
		label:SetContentAlignment(4)

		self.labels[i] = label
	end
end

function PANEL:SetEntry(entry)
	local faction = ix.faction.indices[entry.faction]
	local survived = FormatSurvived(entry.survived)
	local color = entry.bOwn and ix.config.Get("color") or entry.bDead and color_dead or Schema.ui.white
	local texts = {
		entry.rank,
		entry.name != "" and entry.name or L("unknown"),
		entry.level,
		entry.bDead and L("leaderboardDead", survived) or survived,
		entry.playerKills + entry.npcKills,
		entry.playerKills,
		entry.npcKills
	}

	self.color = faction and faction.color

	for i, label in ipairs(self.labels) do
		label:SetText(tostring(texts[i]))
		label:SetTextColor(color)
	end
end

function PANEL:PerformLayout(width, height)
	LayoutColumns(self.labels, width, height)
end

function PANEL:Paint(width, height)
	Schema.ui.DrawRow(width, height, self.color)
end

vgui.Register("ixLeaderboardRow", PANEL, "Panel")

PANEL = {}

function PANEL:Init()
	ix.gui.leaderboard = self

	self:Dock(FILL)
	self.sort = 1
	self.page = 1
	self.pages = 1

	self.header = self:Add("Panel")
	self.header:Dock(TOP)
	self.header:DockMargin(0, 0, 0, 4)
	self.header:SetTall(ix.util.UIScale(36))
	self.header.buttons = {}
	self.header.PerformLayout = function(this, width, height)
		-- the rows are narrower while there's a scrollbar
		LayoutColumns(this.buttons, self.scroll:GetCanvas():GetWide(), height)
	end

	for i, column in ipairs(COLUMNS) do
		local button = self.header:Add("DLabel")
		button:SetFont("ixSignalisTitle")
		button:SetText(L(column.text))
		button:SetContentAlignment(4)

		if (column.sort) then
			button:SetMouseInputEnabled(true)
			button:SetCursor("hand")
			button.DoClick = function()
				self:Request(column.sort, 1)
			end
		end

		self.header.buttons[i] = button
	end

	self.footer = self:Add("Panel")
	self.footer:Dock(BOTTOM)
	self.footer:DockMargin(0, 4, 0, 0)
	self.footer:SetTall(ix.util.UIScale(36))

	self.previous = self:AddPageButton("leaderboardPrevious", LEFT, -1)
	self.next = self:AddPageButton("leaderboardNext", RIGHT, 1)

	self.status = self.footer:Add("DLabel")
	self.status:Dock(FILL)
	self.status:SetFont("ixMenuButtonFontSmall")
	self.status:SetTextColor(Schema.ui.white)
	self.status:SetContentAlignment(5)
	self.status:SetText("")

	self.scroll = self:Add("DScrollPanel")
	self.scroll:Dock(FILL)
	self.scroll:GetCanvas().OnSizeChanged = function()
		self.header:InvalidateLayout()
	end

	self:UpdateHeader()
	self:Request(self.sort, self.page)
end

function PANEL:AddPageButton(text, dock, offset)
	local button = self.footer:Add("DButton")
	button:Dock(dock)
	button:SetWide(ix.util.UIScale(160))
	button:SetFont("ixMenuButtonFontSmall")
	button:SetText(L(text))
	button:SetEnabled(false)
	button.DoClick = function()
		self:Request(self.sort, self.page + offset)
	end

	return button
end

function PANEL:Request(sort, page)
	net.Start("ixLeaderboard")
		net.WriteUInt(sort, 3)
		net.WriteUInt(page, 16)
	net.SendToServer()
end

function PANEL:UpdateHeader()
	for i, column in ipairs(COLUMNS) do
		self.header.buttons[i]:SetTextColor(column.sort == self.sort and ix.config.Get("color") or Schema.ui.white)
	end
end

function PANEL:SetEntries(sort, page, pages, ownRank, entries)
	self.sort = sort
	self.page = page
	self.pages = pages

	self:UpdateHeader()
	self.previous:SetEnabled(page > 1)
	self.next:SetEnabled(page < pages)

	local status = L("leaderboardPage", page, pages)

	if (ownRank > 0) then
		status = status .. "   |   " .. L("leaderboardOwnRank", ownRank)
	end

	self.status:SetText(status)

	self.scroll:Clear()
	self.scroll:GetVBar():SetScroll(0)

	for _, entry in ipairs(entries) do
		self.scroll:Add("ixLeaderboardRow"):SetEntry(entry)
	end
end

vgui.Register("ixLeaderboard", PANEL, "EditablePanel")

net.Receive("ixLeaderboard", function()
	local sort = net.ReadUInt(3)
	local page = net.ReadUInt(16)
	local pages = net.ReadUInt(16)
	local ownRank = net.ReadUInt(32)
	local entries = {}

	for i = 1, net.ReadUInt(8) do
		entries[i] = {
			rank = net.ReadUInt(32),
			name = net.ReadString(),
			faction = net.ReadUInt(8),
			level = net.ReadUInt(16),
			survived = net.ReadInt(32),
			playerKills = net.ReadUInt(32),
			npcKills = net.ReadUInt(32),
			bDead = net.ReadBool(),
			bOwn = net.ReadBool()
		}
	end

	-- the menu could have been closed in the meantime
	if (IsValid(ix.gui.leaderboard)) then
		ix.gui.leaderboard:SetEntries(sort, page, pages, ownRank, entries)
	end
end)

function PLUGIN:CreateMenuButtons(tabs)
	if (!ix.config.Get("leaderboardEnabled", false)) then return end

	tabs["leaderboard"] = function(container)
		container:Add("ixLeaderboard")
	end
end

-- Adds the level and kills to the YOU tab, under faction, class and money.
function PLUGIN:CreateCharacterInfo(panel)
	panel.level = panel:Add("ixListRow")
	panel.level:SetList(panel.list)
	panel.level:Dock(TOP)

	panel.kills = panel:Add("ixListRow")
	panel.kills:SetList(panel.list)
	panel.kills:Dock(TOP)
end

function PLUGIN:UpdateCharacterInfo(panel, character)
	local level = self:GetLevel(character)
	local start = self:GetLevelExperience(level)

	panel.level:SetLabelText(L("level"))
	panel.level:SetText(L("levelProgress", level, character:GetExperience() - start, self:GetLevelExperience(level + 1) - start))
	panel.level:SizeToContents()

	panel.kills:SetLabelText(L("leaderboardKills"))
	panel.kills:SetText(tostring(character:GetPlayerKills() + character:GetNpcKills()))
	panel.kills:SizeToContents()
end
