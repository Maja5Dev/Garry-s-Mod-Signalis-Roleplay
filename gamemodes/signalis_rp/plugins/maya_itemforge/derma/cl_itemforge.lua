local PLUGIN = PLUGIN

local LABEL_WIDTH = 190
local ROW_HEIGHT = 26
local MAX_RESULTS = 200

local function GetItemName(uniqueID)
	local item = ix.item.list[uniqueID]

	return item and L(item.name) or uniqueID
end

-- A window to search for one of many things. entries is a list of {id, name}, callback gets the id
local PANEL = {}

function PANEL:Init()
	self:SetSize(math.min(ScrW() * 0.9, 480), math.min(ScrH() * 0.9, 560))
	self:Center()
	self:MakePopup()

	self.search = self:Add("DTextEntry")
	self.search:Dock(TOP)
	self.search:DockMargin(0, 0, 0, 6)
	self.search:SetTall(ROW_HEIGHT)
	self.search:SetPlaceholderText(L("forgeSearch"))
	self.search:SetUpdateOnType(true)
	self.search.OnValueChange = function()
		self:Populate()
	end

	self.more = self:Add("DLabel")
	self.more:Dock(BOTTOM)
	self.more:SetText("")

	self.list = self:Add("DListView")
	self.list:Dock(FILL)
	self.list:SetMultiSelect(false)
	self.list:AddColumn(L("forgeColumnName"))
	self.list:AddColumn(L("forgeColumnID"))
	self.list.OnRowSelected = function(_, _, line)
		local callback = self.callback

		self:Remove()
		callback(line.entryID)
	end

	self.search:RequestFocus()
end

function PANEL:Setup(title, entries, callback, bNone)
	self:SetTitle(title)
	self.entries = entries
	self.callback = callback
	self.bNone = bNone

	table.sort(entries, function(a, b)
		if (a[2] == b[2]) then
			return a[1] < b[1]
		end

		return a[2] < b[2]
	end)

	self:Populate()
end

function PANEL:Populate()
	local query = string.Trim(self.search:GetValue()):utf8lower()
	local count = 0

	self.list:Clear()

	if (self.bNone and query == "") then
		self.list:AddLine(L("forgeNone"), "")
	end

	for _, entry in ipairs(self.entries) do
		if (query == "" or entry[2]:utf8lower():find(query, 1, true) or entry[1]:lower():find(query, 1, true)) then
			count = count + 1

			-- hundreds of rows at once take a while to make
			if (count > MAX_RESULTS) then break end

			self.list:AddLine(entry[2], entry[1]).entryID = entry[1]
		end
	end

	self.more:SetText(count > MAX_RESULTS and L("forgeMore", MAX_RESULTS) or "")
end

vgui.Register("ixItemForgePicker", PANEL, "DFrame")

local function PickItem(title, callback, bNone, filter)
	local entries = {}

	for uniqueID, item in pairs(ix.item.list) do
		if (!filter or filter(item)) then
			entries[#entries + 1] = {uniqueID, GetItemName(uniqueID)}
		end
	end

	vgui.Create("ixItemForgePicker"):Setup(title, entries, callback, bNone)
end

local function PickWeapon(title, callback)
	local entries = {}

	for _, weapon in ipairs(weapons.GetList()) do
		local class = weapon.ClassName

		-- the bases of other weapons can't be used
		if (class and !class:find("_base", 1, true)) then
			entries[#entries + 1] = {class, isstring(weapon.PrintName) and language.GetPhrase(weapon.PrintName) or class}
		end
	end

	vgui.Create("ixItemForgePicker"):Setup(title, entries, callback)
end

-- How every type of field is edited. They get the row to put their controls in, the current value, and a function to
-- change it. Returning a number makes the row that tall.
local editors = {}

function editors.string(row, field, value, SetValue)
	local entry = row:Add("DTextEntry")
	entry:Dock(FILL)
	entry:SetText(value or "")
	entry.OnChange = function(this)
		SetValue(this:GetValue())
	end

	return nil, entry
end

editors.model = editors.string
editors.sound = editors.string

function editors.text(row, field, value, SetValue)
	local _, entry = editors.string(row, field, value, SetValue)
	entry:SetMultiline(true)

	return 90
end

function editors.pages(row, field, value, SetValue)
	local hint = row:Add("DLabel")
	hint:Dock(BOTTOM)
	hint:SetText(L("forgePagesHint"))

	local _, entry = editors.string(row, field, table.concat(value or {}, "\n---\n"), function(text)
		SetValue(string.Explode("\n%-%-%-+[ \t]*\n", text, true))
	end)
	entry:SetMultiline(true)

	return 240
end

function editors.number(row, field, value, SetValue)
	local entry = row:Add("DNumberWang")
	entry:Dock(LEFT)
	entry:SetWide(90)
	entry:SetMinMax(field.min, field.max)
	entry:SetDecimals(field.decimals or 0)
	entry:SetInterval(field.decimals and 0.1 or 1)
	entry:SetValue(value)
	entry.OnValueChanged = function(_, newValue)
		SetValue(tonumber(newValue))
	end
end

function editors.bool(row, field, value, SetValue)
	local box = row:Add("DCheckBox")
	box:SetPos(LABEL_WIDTH + 6, 5)
	box:SetSize(16, 16)
	box:SetChecked(value)
	box.OnChange = function(_, bChecked)
		SetValue(bChecked)
	end
end

function editors.choice(row, field, value, SetValue)
	local combo = row:Add("DComboBox")
	combo:Dock(FILL)
	combo:SetSortItems(false)

	if (!field.required and field.default == nil) then
		combo:AddChoice(L(field.key == "category" and "forgeDefault" or "forgeNone"), false, value == nil)
	end

	local options = field.GetOptions()

	table.sort(options, function(a, b)
		return a[2] < b[2]
	end)

	for _, option in ipairs(options) do
		combo:AddChoice(option[2], option[1], value == option[1])
	end

	combo.OnSelect = function(_, _, _, newValue)
		SetValue(newValue or nil)
	end
end

local function AddPickButton(row, text, DoClick)
	local button = row:Add("DButton")
	button:Dock(FILL)
	button:SetText(text)
	button.DoClick = DoClick

	return button
end

function editors.item(row, field, value, SetValue)
	local button

	button = AddPickButton(row, value and GetItemName(value) or L("forgeNone"), function()
		PickItem(L("forge_" .. field.key), function(uniqueID)
			SetValue(uniqueID)

			if (IsValid(button)) then
				button:SetText(uniqueID and GetItemName(uniqueID) or L("forgeNone"))
			end
		end, true)
	end)
end

function editors.weapon(row, field, value, SetValue)
	local button

	button = AddPickButton(row, value or L("forgeChoose"), function()
		PickWeapon(L("forge_" .. field.key), function(class)
			SetValue(class)

			if (IsValid(button)) then
				button:SetText(class)
			end
		end)
	end)
end

function editors.items(row, field, value, SetValue)
	local items = table.Copy(value or {})
	local Rebuild

	local function Changed()
		SetValue(#items > 0 and items or nil)
		Rebuild()
	end

	local container = row:Add("Panel")
	container:Dock(FILL)

	Rebuild = function()
		container:Clear()

		for index, info in ipairs(items) do
			local line = container:Add("Panel")
			line:Dock(TOP)
			line:DockMargin(0, 0, 0, 2)
			line:SetTall(ROW_HEIGHT)

			local remove = line:Add("DButton")
			remove:Dock(RIGHT)
			remove:SetWide(ROW_HEIGHT)
			remove:SetText("X")
			remove.DoClick = function()
				table.remove(items, index)
				Changed()
			end

			if (field.maxAmount > 1) then
				local amount = line:Add("DNumberWang")
				amount:Dock(RIGHT)
				amount:DockMargin(0, 0, 4, 0)
				amount:SetWide(60)
				amount:SetMinMax(1, field.maxAmount)
				amount:SetDecimals(0)
				amount:SetValue(info[2])
				amount.OnValueChanged = function(_, newValue)
					info[2] = tonumber(newValue) or 1
					SetValue(items)
				end
			end

			local name = line:Add("DLabel")
			name:Dock(FILL)
			name:SetText(GetItemName(info[1]))
		end

		local bFull = #items >= field.maxCount

		if (!bFull) then
			local add = container:Add("DButton")
			add:Dock(TOP)
			add:SetTall(ROW_HEIGHT)
			add:SetText(L("forgeAdd"))
			add.DoClick = function()
				PickItem(L("forge_" .. field.key), function(uniqueID)
					if (!IsValid(container)) then return end

					for _, info in ipairs(items) do
						if (info[1] == uniqueID) then return end
					end

					items[#items + 1] = {uniqueID, 1}
					Changed()
				end)
			end
		end

		row:SetTall((#items + (bFull and 0 or 1)) * (ROW_HEIGHT + 2))
	end

	Rebuild()
end

PANEL = {}

function PANEL:Init()
	self:SetSize(math.min(ScrW() * 0.9, 980), math.min(ScrH() * 0.9, 720))
	self:Center()
	self:SetTitle(L("forgeTitle"))
	self:MakePopup()

	self:CreateList()
	self:CreateEditor()
	self:PopulateList()
end

function PANEL:CreateList()
	local left = self:Add("Panel")
	left:Dock(LEFT)
	left:DockMargin(0, 0, 8, 0)
	left:SetWide(300)

	self.search = left:Add("DTextEntry")
	self.search:Dock(TOP)
	self.search:DockMargin(0, 0, 0, 6)
	self.search:SetTall(ROW_HEIGHT)
	self.search:SetPlaceholderText(L("forgeSearch"))
	self.search:SetUpdateOnType(true)
	self.search.OnValueChange = function()
		self:PopulateList()
	end

	local copy = left:Add("DButton")
	copy:Dock(BOTTOM)
	copy:DockMargin(0, 4, 0, 0)
	copy:SetTall(28)
	copy:SetText(L("forgeCopy"))
	copy.DoClick = function()
		self:CheckUnsaved(function()
			PickItem(L("forgeCopyTitle"), function(uniqueID)
				if (IsValid(self) and ix.item.list[uniqueID]) then
					self:Edit(nil, PLUGIN:GetDefinitionFromItem(ix.item.list[uniqueID]))
					self.bChanged = true
				end
			end, false, function(item)
				return PLUGIN:GetKindByBase(item.base) != nil
			end)
		end)
	end

	local new = left:Add("DButton")
	new:Dock(BOTTOM)
	new:DockMargin(0, 6, 0, 0)
	new:SetTall(28)
	new:SetText(L("forgeNew"))
	new.DoClick = function()
		self:CheckUnsaved(function()
			self:Edit(nil, {kind = "misc"})
		end)
	end

	self.showArchived = left:Add("DCheckBoxLabel")
	self.showArchived:Dock(BOTTOM)
	self.showArchived:DockMargin(0, 6, 0, 0)
	self.showArchived:SetText(L("forgeShowArchived"))
	self.showArchived.OnChange = function()
		self:PopulateList()
	end

	self.list = left:Add("DListView")
	self.list:Dock(FILL)
	self.list:SetMultiSelect(false)
	self.list:AddColumn(L("forgeColumnName"))
	self.list:AddColumn(L("forgeColumnKind")):SetFixedWidth(110)
	self.list.OnRowSelected = function(_, _, line)
		-- also called when the list selects the current one again
		if (self.bPopulating or line.uniqueID == self.uniqueID) then return end

		self:CheckUnsaved(function()
			self:SelectItem(line.uniqueID)
		end, function()
			self:PopulateList()
		end)
	end
end

function PANEL:CreateEditor()
	self.editor = self:Add("Panel")
	self.editor:Dock(FILL)

	local top = self.editor:Add("Panel")
	top:Dock(TOP)
	top:DockMargin(0, 0, 0, 6)
	top:SetTall(80)

	self.icon = top:Add("SpawnIcon")
	self.icon:Dock(LEFT)
	self.icon:DockMargin(0, 0, 10, 0)
	self.icon:SetWide(80)
	self.icon:SetMouseInputEnabled(false)
	self.icon:SetVisible(false)

	self.header = top:Add("DLabel")
	self.header:Dock(FILL)
	self.header:SetFont("ixMediumFont")
	self.header:SetText(L("forgeHint"))

	self.bottom = self.editor:Add("Panel")
	self.bottom:Dock(BOTTOM)
	self.bottom:DockMargin(0, 6, 0, 0)
	self.bottom:SetTall(30)
	self.bottom:SetVisible(false)

	self.save = self:AddButton("forgeSave", RIGHT, function()
		PLUGIN:SendItem(self.uniqueID, self.definition)
	end)

	self.give = self:AddButton("forgeGive", RIGHT, function()
		PLUGIN:SendAction(self.uniqueID, PLUGIN.ACTION_GIVE, self.amount:GetValue())
	end)

	self.amount = self.bottom:Add("DNumberWang")
	self.amount:Dock(RIGHT)
	self.amount:DockMargin(6, 0, 0, 0)
	self.amount:SetWide(50)
	self.amount:SetMinMax(1, PLUGIN.maxGive)
	self.amount:SetDecimals(0)
	self.amount:SetValue(1)

	self.archive = self:AddButton("forgeArchive", LEFT, function()
		-- the server sends the item back, which would undo everything that isn't saved
		self:CheckUnsaved(function()
			local bArchived = PLUGIN.items[self.uniqueID].archived

			PLUGIN:SendAction(self.uniqueID, bArchived and PLUGIN.ACTION_RESTORE or PLUGIN.ACTION_ARCHIVE)
		end)
	end)

	self.delete = self:AddButton("forgeDelete", LEFT, function()
		local uniqueID = self.uniqueID

		Derma_Query(L("forgeDeleteSure", self.definition.name), L("forgeDelete"), L("forgeYes"), function()
			PLUGIN:SendAction(uniqueID, PLUGIN.ACTION_DELETE)
		end, L("forgeNo"))
	end)

	self.scroll = self.editor:Add("DScrollPanel")
	self.scroll:Dock(FILL)
end

function PANEL:AddButton(text, dock, DoClick)
	local button = self.bottom:Add("DButton")
	button:Dock(dock)
	button:DockMargin(dock == RIGHT and 6 or 0, 0, dock == LEFT and 6 or 0, 0)
	button:SetWide(110)
	button:SetText(L(text))
	button.DoClick = DoClick

	return button
end

-- Calls callback if nothing would be lost, or once they're fine with it
function PANEL:CheckUnsaved(callback, cancel)
	if (!self.bChanged) then
		callback()
		return
	end

	Derma_Query(L("forgeDiscard"), L("forgeTitle"), L("forgeYes"), function()
		if (!IsValid(self)) then return end

		self.bChanged = false
		callback()
	end, L("forgeNo"), function()
		if (IsValid(self) and cancel) then
			cancel()
		end
	end)
end

function PANEL:PopulateList()
	local query = string.Trim(self.search:GetValue()):utf8lower()

	self.bPopulating = true
	self.list:Clear()

	for uniqueID, definition in SortedPairsByMemberValue(PLUGIN.items, "name") do
		if (definition.archived and !self.showArchived:GetChecked() and uniqueID != self.uniqueID) then continue end

		if (query == "" or definition.name:utf8lower():find(query, 1, true) or uniqueID:find(query, 1, true)) then
			local name = definition.archived and L("forgeArchived", definition.name) or definition.name
			local line = self.list:AddLine(name, L("forgeKind_" .. definition.kind))
			line.uniqueID = uniqueID

			if (uniqueID == self.uniqueID) then
				self.list:SelectItem(line)
			end
		end
	end

	self.bPopulating = false
end

function PANEL:SelectItem(uniqueID)
	if (!PLUGIN.items[uniqueID]) then return end

	self:Edit(uniqueID, table.Copy(PLUGIN.items[uniqueID]))
end

function PANEL:OnItemRemoved(uniqueID)
	if (self.uniqueID == uniqueID) then
		self.uniqueID, self.definition, self.bChanged = nil, nil, false
		self.scroll:Clear()
		self.bottom:SetVisible(false)
		self.icon:SetVisible(false)
		self.header:SetText(L("forgeHint"))
	end

	self:PopulateList()
end

-- uniqueID is nil for new items
function PANEL:Edit(uniqueID, definition)
	local bSame = uniqueID and uniqueID == self.uniqueID
	local scroll = bSame and self.scroll:GetVBar():GetScroll() or 0

	self.uniqueID = uniqueID
	self.definition = definition
	self.bChanged = false

	self:PopulateForm()
	self:PopulateList()

	self.bottom:SetVisible(true)
	self.give:SetVisible(uniqueID != nil and !definition.archived)
	self.amount:SetVisible(uniqueID != nil and !definition.archived)
	self.archive:SetVisible(uniqueID != nil)
	self.archive:SetText(L(definition.archived and "forgeRestore" or "forgeArchive"))
	self.delete:SetVisible(uniqueID != nil and definition.archived == true)
	self.bottom:InvalidateLayout()

	if (scroll > 0) then
		self.scroll:InvalidateLayout(true)
		self.scroll:GetVBar():SetScroll(scroll)
	end
end

function PANEL:UpdateHeader()
	local model = self.definition.model

	self.header:SetText((self.definition.name or "") .. "\n" .. (self.uniqueID or L("forgeUnsaved")))
	self.icon:SetVisible(isstring(model) and model:EndsWith(".mdl") and file.Exists(model, "GAME"))

	if (self.icon:IsVisible()) then
		self.icon:SetModel(model, self.definition.skin or 0)
	end

	self.icon:InvalidateParent()
end

function PANEL:AddRow(text)
	local row = self.scroll:Add("Panel")
	row:Dock(TOP)
	row:DockMargin(0, 0, 8, 4)
	row:SetTall(ROW_HEIGHT)

	local label = row:Add("DLabel")
	label:Dock(LEFT)
	label:DockMargin(0, 0, 6, 0)
	label:SetWide(LABEL_WIDTH)
	label:SetText(text)

	return row
end

function PANEL:AddSection(section)
	local header = self.scroll:Add("DLabel")
	header:Dock(TOP)
	header:DockMargin(0, 8, 8, 6)
	header:SetFont("ixMediumFont")
	header:SetTextColor(ix.config.Get("color"))
	header:SetText(L("forgeSection_" .. section))
	header:SizeToContentsY()
end

function PANEL:AddKindRow()
	local row = self:AddRow(L("forgeKind"))

	if (self.uniqueID) then
		local label = row:Add("DLabel")
		label:Dock(FILL)
		label:SetText(L("forgeKind_" .. self.definition.kind))

		return
	end

	local combo = row:Add("DComboBox")
	combo:Dock(FILL)
	combo:SetSortItems(false)

	for _, kind in ipairs(PLUGIN.kinds) do
		if (PLUGIN:GetKind(kind.id)) then
			combo:AddChoice(L("forgeKind_" .. kind.id), kind.id, kind.id == self.definition.kind)
		end
	end

	combo.OnSelect = function(_, _, _, kindID)
		self.definition.kind = kindID
		self.bChanged = true

		-- the combo box is part of what gets removed
		timer.Simple(0, function()
			if (IsValid(self)) then
				self:PopulateForm()
			end
		end)
	end
end

function PANEL:PopulateForm()
	local definition = self.definition
	local section

	self.scroll:Clear()
	self:AddKindRow()

	for _, field in ipairs(PLUGIN:GetFields(definition.kind)) do
		if (field.section != section) then
			section = field.section
			self:AddSection(section)
		end

		local row = self:AddRow(L("forge_" .. field.key))

		local height = editors[field.type](row, field, PLUGIN:GetValue(definition, field), function(value)
			definition[field.key] = value
			self.bChanged = true

			if (field.key == "name" or field.key == "model" or field.key == "skin") then
				self:UpdateHeader()
			end
		end)

		if (height) then
			row:SetTall(height)
		end
	end

	self:UpdateHeader()
end

vgui.Register("ixItemForge", PANEL, "DFrame")
