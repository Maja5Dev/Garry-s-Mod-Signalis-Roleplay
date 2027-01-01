local PLUGIN = PLUGIN

local COLOR_BACK = Color(20, 20, 22, 220)
local COLOR_TEXT = Color(225, 225, 220)
local COLOR_HINT = Color(150, 150, 145)
local COLOR_ALERT = Color(204, 53, 0)

local PANEL = {}

function PANEL:Init()
	self:SetSize(560, math.min(ScrH() - 80, 640))
	self:Center()
	self:MakePopup()

	self.bottom = self:Add("Panel")
	self.bottom:Dock(BOTTOM)
	self.bottom:DockMargin(0, 6, 0, 0)

	self.content = self:Add("DScrollPanel")
	self.content:Dock(FILL)
	self.content.Paint = function(_, width, height)
		surface.SetDrawColor(COLOR_BACK)
		surface.DrawRect(0, 0, width, height)
	end
end

function PANEL:AddText(text, color, font, bottomMargin)
	local label = self.content:Add("DLabel")
	label:Dock(TOP)
	label:DockMargin(8, 0, 8, bottomMargin or 0)
	label:SetFont(font or "ixSmallFont")
	label:SetTextColor(color or COLOR_TEXT)
	label:SetText(text)
	label:SetWrap(true)
	label:SetAutoStretchVertical(true)

	return label
end

local function AddDepartments(comboBox, selected)
	comboBox:SetSortItems(false)

	for id, department in SortedPairsByMemberValue(SH_DEPARTMENTS, "name") do
		comboBox:AddChoice(department.name, id, id == selected)
	end
end

function PANEL:SetTerminal(terminal)
	self.terminal = terminal
	self:SetTitle(terminal:GetLabel() != "" and terminal:GetLabel() or L("commTerminal"))

	local row = self.bottom:Add("Panel")
	row:Dock(TOP)
	row:SetTall(26)

	local label = row:Add("DLabel")
	label:Dock(LEFT)
	label:SetWide(30)
	label:SetText(L("commTo"))

	self.department = row:Add("DComboBox")
	self.department:Dock(FILL)
	AddDepartments(self.department, PLUGIN.department)

	row = self.bottom:Add("Panel")
	row:Dock(TOP)
	row:DockMargin(0, 4, 0, 0)
	row:SetTall(28)

	local button = row:Add("DButton")
	button:Dock(RIGHT)
	button:DockMargin(4, 0, 0, 0)
	button:SetWide(90)
	button:SetText(L("commSend"))
	button.DoClick = function()
		self:SendMessage()
	end

	self.entry = row:Add("DTextEntry")
	self.entry:Dock(FILL)
	self.entry:SetPlaceholderText(L("commMessageHint"))
	self.entry:SetMaximumCharCount(PLUGIN.maxMessageLength)
	self.entry.OnEnter = function()
		self:SendMessage()
	end

	local height = 58

	if (PLUGIN:IsElectrician(LocalPlayer())) then
		self:AddRename()
		height = height + 30
	end

	if (LocalPlayer():IsStaff()) then
		self:AddOwner()
		height = height + 30
	end

	self.bottom:SetTall(height)
end

function PANEL:AddRename()
	local row = self.bottom:Add("Panel")
	row:Dock(TOP)
	row:DockMargin(0, 4, 0, 0)
	row:SetTall(26)

	local button = row:Add("DButton")
	button:Dock(RIGHT)
	button:DockMargin(4, 0, 0, 0)
	button:SetWide(90)
	button:SetText(L("powerUIRename"))

	local entry = row:Add("DTextEntry")
	entry:Dock(FILL)
	entry:SetPlaceholderText(L("powerUILabel"))
	entry:SetValue(self.terminal:GetLabel())

	button.DoClick = function()
		net.Start("ixElectricalAction")
			net.WriteEntity(self.terminal)
			net.WriteString("rename")
			net.WriteString(entry:GetValue())
		net.SendToServer()
	end
end

function PANEL:AddOwner()
	local row = self.bottom:Add("Panel")
	row:Dock(TOP)
	row:DockMargin(0, 4, 0, 0)
	row:SetTall(26)

	local label = row:Add("DLabel")
	label:Dock(LEFT)
	label:SetWide(210)
	label:SetText(L("commDepartment"))

	local owner = row:Add("DComboBox")
	owner:Dock(FILL)
	AddDepartments(owner, self.terminal:GetDepartment())

	owner.OnSelect = function(_, _, _, id)
		net.Start("ixCommTerminalDepartment")
			net.WriteEntity(self.terminal)
			net.WriteString(id)
		net.SendToServer()
	end
end

function PANEL:SendMessage()
	local _, department = self.department:GetSelected()
	local text = string.Trim(self.entry:GetValue())

	if (!department or text == "") then return end

	net.Start("ixCommTerminalSend")
		net.WriteEntity(self.terminal)
		net.WriteString(department)
		net.WriteString(text)
	net.SendToServer()

	self.entry:SetValue("")
end

function PANEL:AddGrid(grid)
	self:AddText(L("commGrid"), COLOR_ALERT, "ixMediumFont")
	self:AddText(L("commGridSummary", grid.supply, grid.demand))

	for _, info in ipairs(grid.reactors) do
		-- wood generators have no condition, only ash
		self:AddText(L(info.ash and "commGridWood" or "commGridReactor", info.name, info.output, info.temperature, info.fuel,
			info.ash or info.condition))
	end

	for _, info in ipairs(grid.batteries) do
		self:AddText(L("commGridBattery", info.name, info.charge, info.condition))
	end

	for _, info in ipairs(grid.junctions) do
		local problem = info.fault != PLUGIN.FAULT_NONE and "powerFault" .. info.fault
			or info.bSwitchedOff and "powerSwitchedOff" or "commGridUnpowered"

		self:AddText(L("commGridJunction", info.name, L(problem)), COLOR_ALERT)
	end

	for _, names in ipairs(grid.wires) do
		self:AddText(L("commGridWire", names[1], names[2]), COLOR_ALERT)
	end

	if (#grid.junctions == 0 and #grid.wires == 0) then
		self:AddText(L("commGridFine"), COLOR_HINT)
	end
end

function PANEL:AddMessage(message)
	local author = L("commSystem")
	local text = message.text

	if (message.phrase) then
		text = L(message.phrase, unpack(message.arguments))
	else
		local from = SH_DEPARTMENTS[message.from]

		author = string.format("%s (%s)", message.author, message.job or from and from.name or L("commVisitor"))
	end

	local to = SH_DEPARTMENTS[message.to]

	self:AddText(string.format("%s   %s > %s", os.date("%d.%m. %H:%M", message.time), author, to and to.name or message.to),
		COLOR_HINT)
	self:AddText(text, message.phrase and COLOR_ALERT or COLOR_TEXT, nil, 8)
end

function PANEL:SetInfo(info)
	self.content:Clear()

	if (!info.bCanRead) then
		local department = SH_DEPARTMENTS[self.terminal:GetDepartment()]

		self:AddText(L("commRestricted", department and department.name or "?"), COLOR_HINT)
		return
	end

	if (info.grid) then
		self:AddGrid(info.grid)
	end

	for _, line in ipairs(info.report) do
		self:AddText(L(line.phrase, unpack(line.arguments or {})), (line.bAlert or line.bTitle) and COLOR_ALERT or nil,
			line.bTitle and "ixMediumFont" or nil)
	end

	self:AddText(L("commMessages"), COLOR_ALERT, "ixMediumFont"):DockMargin(8, 12, 8, 0)

	for _, message in ipairs(info.messages) do
		self:AddMessage(message)
	end

	if (#info.messages == 0) then
		self:AddText(L("commNoMessages"), COLOR_HINT)
	end
end

function PANEL:Think()
	self.BaseClass.Think(self)

	if (!IsValid(self.terminal) or !LocalPlayer():Alive() or !PLUGIN:IsPowered(self.terminal)
	or !PLUGIN:IsInReach(LocalPlayer(), self.terminal)) then
		self:Remove()
	end
end

function PANEL:OnRemove()
	if (!IsValid(self.terminal)) then return end

	net.Start("ixCommTerminalClose")
		net.WriteEntity(self.terminal)
	net.SendToServer()
end

vgui.Register("ixCommTerminal", PANEL, "DFrame")

net.Receive("ixCommTerminalOpen", function()
	local terminal = net.ReadEntity()
	local info = net.ReadTable()

	if (!IsValid(terminal)) then return end

	local panel = ix.gui.commTerminal

	-- An open window only gets new messages, so whatever is being typed stays
	if (!IsValid(panel) or panel.terminal != terminal) then
		if (IsValid(panel)) then
			panel:Remove()
		end

		panel = vgui.Create("ixCommTerminal")
		panel:SetTerminal(terminal)
		ix.gui.commTerminal = panel
	end

	panel:SetInfo(info)
end)
