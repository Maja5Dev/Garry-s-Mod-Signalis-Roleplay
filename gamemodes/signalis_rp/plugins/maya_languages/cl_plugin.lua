local PLUGIN = PLUGIN

local COLOR_UNKNOWN = Color(220, 90, 90)
local COLOR_RECOGNIZED = Color(120, 170, 240)
local COLOR_PARTIAL = Color(100, 200, 230)
local COLOR_FLUENT = Color(110, 200, 130)

-- understanding is set by the server: full and partial come with text, recognized and unknown come without any.
function PLUGIN:FormatLanguageLine(language, mode, name, text, understanding)
	local key = "language" .. (language.bSign and "Sign" or "") .. self.modes[mode].key

	if (understanding == "full" or understanding == "partial") then
		return L(key, name, language.name, text)
	elseif (understanding == "recognized") then
		return L(key .. "Something", name, language.name)
	end

	local line = language.unknown[mode]

	if (istable(line)) then
		line = line[math.random(#line)]
	end

	return line and string.format(line, name) or L(key .. "Unknown", name)
end

local function GetFluencyColor(fluency)
	if (!fluency) then
		return COLOR_UNKNOWN
	elseif (fluency == 0) then
		return COLOR_RECOGNIZED
	end

	return fluency >= 100 and COLOR_FLUENT or COLOR_PARTIAL
end

-- Languages grouped by category, in the order of PLUGIN.categories and then by name.
local function GetSortedCategories(filter)
	local categories = {}

	for _, language in pairs(PLUGIN.languages) do
		if (filter(language)) then
			categories[language.category] = categories[language.category] or {}
			table.insert(categories[language.category], language)
		end
	end

	local sorted = {}

	for category, languages in pairs(categories) do
		table.SortByMember(languages, "name", true)
		sorted[#sorted + 1] = {name = category, languages = languages, order = table.KeyFromValue(PLUGIN.categories, category) or 100}
	end

	table.sort(sorted, function(a, b)
		if (a.order != b.order) then
			return a.order < b.order
		end

		return a.name < b.name
	end)

	return sorted
end

function PLUGIN:PopulateHelpMenu(tabs)
	tabs["languages"] = function(container)
		self:BuildLanguageHelp(container)
	end
end

function PLUGIN:BuildLanguageHelp(container)
	container:Clear()

	local character = LocalPlayer():GetCharacter()

	if (!character) then return end

	local speaking = self:GetSpeakLanguage(character)
	local bPolyglot = character:HasFlags(self.POLYGLOT_FLAG)

	local info = container:Add("DLabel")
	info:SetFont("ixSmallFont")
	info:SetText(bPolyglot and L("languageHelpPolyglot") or L("languageHelpInfo", speaking and speaking.name or L("languageHelpNone")))
	info:SetContentAlignment(5)
	info:SetTextColor(color_white)
	info:SetExpensiveShadow(1, color_black)
	info:Dock(TOP)
	info:DockMargin(0, 0, 0, 8)
	info:SizeToContents()
	info:SetTall(info:GetTall() + 16)

	info.Paint = function(_, width, height)
		Schema.ui.DrawBox(0, 0, width, height, Schema.ui.black, Schema.ui.line, 8, 0.85)
	end

	-- Hidden languages only show up once the character knows them, staff see everything.
	local bStaff = LocalPlayer():IsStaff()
	local categories = GetSortedCategories(function(language)
		return !language.bHidden or bStaff or character:GetLanguageFluency(language.uniqueID) != nil
	end)

	for _, category in ipairs(categories) do
		local header = container:Add("DLabel")
		header:SetFont("ixMediumFont")
		header:SetText(category.name)
		header:SetTextColor(ix.config.Get("color"))
		header:SetExpensiveShadow(1, color_black)
		header:Dock(TOP)
		header:DockMargin(0, 8, 0, 4)
		header:SizeToContents()

		for _, language in ipairs(category.languages) do
			self:AddHelpRow(container, character, language, language == speaking)
		end
	end
end

function PLUGIN:AddHelpRow(container, character, language, bSpeaking)
	local fluency = character:GetLanguageFluency(language.uniqueID)
	local bCanSpeak = character:CanSpeakLanguage(language.uniqueID)

	local row = container:Add("DButton")
	row:SetText("")
	row:Dock(TOP)
	row:DockMargin(0, 0, 0, 4)
	row:DockPadding(8, 4, 8, 4)
	row:SetCursor(bCanSpeak and "hand" or "arrow")

	row.Paint = function(panel, width, height)
		local bHovered = bCanSpeak and panel:IsHovered()

		Schema.ui.DrawBox(0, 0, width, height, Schema.ui.black, bHovered and Schema.ui.white or Schema.ui.line, 8, bHovered and 0.95 or 0.7)

		-- The bar on the left shows the fluency tier, the language being spoken gets a full outline.
		surface.SetDrawColor(GetFluencyColor(fluency))
		surface.DrawRect(0, 0, 3, height)

		if (bSpeaking) then
			Schema.ui.DrawOutline(0, 0, width, height, GetFluencyColor(fluency), 8)
		end
	end

	row.DoClick = function()
		if (!bCanSpeak or bSpeaking) then return end

		ix.command.Send("SpeakLanguage", language.uniqueID)

		-- The new choice comes back as character data, give it a moment before redrawing.
		timer.Simple(0.5, function()
			if (IsValid(container)) then
				self:BuildLanguageHelp(container)
			end
		end)
	end

	local title = row:Add("DLabel")
	title:SetFont("ixMediumLightFont")
	title:SetText(language.formalName and string.format("%s (%s)", language.formalName, language.name) or language.name)
	title:SetTextColor(color_white)
	title:SetMouseInputEnabled(false)
	title:Dock(TOP)
	title:SizeToContents()

	local level = title:Add("DLabel")
	level:SetFont("ixSmallFont")
	level:SetText(self:GetFluencyLabel(fluency))
	level:SetTextColor(GetFluencyColor(fluency))
	level:Dock(RIGHT)
	level:SizeToContents()

	local description

	if (language.description) then
		description = row:Add("DLabel")
		description:SetFont("ixSmallFont")
		description:SetText(language.description)
		description:SetTextColor(Color(200, 200, 200))
		description:SetMouseInputEnabled(false)
		description:SetWrap(true)
		description:SetAutoStretchVertical(true)
		description:Dock(TOP)
	end

	-- The description only knows its height once it has wrapped to the row's width, so the row follows it.
	row.PerformLayout = function(panel, width, height)
		local _, top, _, bottom = panel:GetDockPadding()
		local tall = top + bottom + title:GetTall() + (IsValid(description) and description:GetTall() or 0)

		if (height != tall) then
			panel:SetTall(tall)
		end
	end
end

-- Admin menu, every language with a checkbox for knowing it and a slider for how well.
function PLUGIN:ShowLanguageMenu(target, languages)
	if (IsValid(self.menu)) then
		self.menu:Remove()
	end

	local frame = vgui.Create("DFrame")
	frame:SetTitle(L("languageMenuTitle", target:Name()))
	frame:SetSize(520, ScrH() * 0.7)
	frame:Center()
	frame:MakePopup()
	self.menu = frame

	local search = frame:Add("DTextEntry")
	search:Dock(TOP)
	search:DockMargin(0, 0, 0, 4)
	search:SetPlaceholderText(L("languageMenuSearch"))

	local saveButton = frame:Add("DButton")
	saveButton:Dock(BOTTOM)
	saveButton:DockMargin(0, 4, 0, 0)
	saveButton:SetTall(28)
	saveButton:SetText(L("languageMenuSave"))

	local scroll = frame:Add("DScrollPanel")
	scroll:Dock(FILL)

	local rows = {}

	for _, category in ipairs(GetSortedCategories(function() return true end)) do
		local header = scroll:Add("DLabel")
		header:SetFont("ixMediumLightFont")
		header:SetText(category.name)
		header:SetTextColor(ix.config.Get("color"))
		header:Dock(TOP)
		header:DockMargin(0, 6, 0, 2)
		header:SizeToContents()

		for _, language in ipairs(category.languages) do
			local row = scroll:Add("Panel")
			row:Dock(TOP)
			row:SetTall(24)
			row.header = header
			row.search = (language.name .. " " .. (language.formalName or "") .. " " .. language.uniqueID):lower()

			local known = row:Add("DCheckBoxLabel")
			known:Dock(LEFT)
			known:SetWide(170)
			known:SetText(language.formalName or language.name)
			known:SetChecked(languages[language.uniqueID] != nil)

			local slider = row:Add("DNumSlider")
			slider:Dock(FILL)
			slider:SetMinMax(0, 100)
			slider:SetDecimals(0)
			slider:SetValue(languages[language.uniqueID] or 100)
			slider:SetEnabled(known:GetChecked())

			known.OnChange = function(_, bChecked)
				slider:SetEnabled(bChecked)
			end

			rows[language.uniqueID] = {panel = row, known = known, slider = slider}
		end
	end

	-- Hides rows that don't match, and the headers of categories with nothing left in them.
	search.OnChange = function()
		local text = search:GetValue():lower()
		local visibleHeaders = {}

		for _, row in pairs(rows) do
			local bVisible = text == "" or row.panel.search:find(text, 1, true) != nil

			row.panel:SetVisible(bVisible)
			visibleHeaders[row.panel.header] = visibleHeaders[row.panel.header] or bVisible
		end

		for header, bVisible in pairs(visibleHeaders) do
			header:SetVisible(bVisible)
		end

		scroll:InvalidateLayout()
	end

	saveButton.DoClick = function()
		local result = {}

		for uniqueID, row in pairs(rows) do
			if (row.known:GetChecked()) then
				result[uniqueID] = math.Round(row.slider:GetValue())
			end
		end

		if (IsValid(target)) then
			net.Start("ixLanguageMenuSave")
				net.WriteEntity(target)
				net.WriteTable(result)
			net.SendToServer()
		end

		frame:Close()
	end
end

net.Receive("ixLanguageMenu", function()
	local target = net.ReadEntity()
	local languages = net.ReadTable()

	if (IsValid(target)) then
		PLUGIN:ShowLanguageMenu(target, languages)
	end
end)
