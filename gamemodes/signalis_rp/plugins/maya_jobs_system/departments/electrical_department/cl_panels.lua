local PLUGIN = PLUGIN

local COLOR_BACK = Color(20, 20, 22, 220)
local COLOR_FILL = Color(204, 53, 0)
local COLOR_GOOD = Color(80, 150, 80)
local COLOR_GOOD_ZONE = Color(60, 110, 60, 160)
local COLOR_BAD = Color(200, 38, 19)
local COLOR_TEXT = Color(225, 225, 220)
local COLOR_HINT = Color(150, 150, 145)

local SEND_DELAY = 0.2 -- sliders wait this long after the last change before telling the server

local function SendAction(entity, action, value)
	if (!IsValid(entity)) then return end

	net.Start("ixElectricalAction")
		net.WriteEntity(entity)
		net.WriteString(action)
		net.WriteString(tostring(value or ""))
	net.SendToServer()
end

-- A reading with a name, a value and a bar that can have a green zone.
local PANEL = {}

function PANEL:Init()
	self:Dock(TOP)
	self:DockMargin(0, 0, 0, 4)
	self:SetTall(26)
end

-- GetValue returns the text, how full the bar is from 0 to 1, and optionally its color.
function PANEL:Setup(name, GetValue, zoneFrom, zoneTo)
	self.name = name
	self.GetReading = GetValue
	self.zoneFrom, self.zoneTo = zoneFrom, zoneTo
end

function PANEL:Paint(width, height)
	local text, fraction, color = self.GetReading()

	surface.SetDrawColor(COLOR_BACK)
	surface.DrawRect(0, 0, width, height)

	if (fraction) then
		if (self.zoneFrom) then
			surface.SetDrawColor(COLOR_GOOD_ZONE)
			surface.DrawRect(width * self.zoneFrom, 0, width * (self.zoneTo - self.zoneFrom), height)
		end

		surface.SetDrawColor(color or COLOR_FILL)
		surface.DrawRect(0, height - 5, width * math.Clamp(fraction, 0, 1), 5)
	end

	draw.SimpleText(self.name, "ixSmallFont", 6, height * 0.4, COLOR_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(text, "ixSmallFont", width - 6, height * 0.4, COLOR_TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("ixElectricalReading", PANEL, "Panel")

PANEL = {}

function PANEL:Init()
	self:SetSize(440, math.min(ScrH() - 80, 700))
	self:Center()
	self:MakePopup()

	self.content = self:Add("DScrollPanel")
	self.content:Dock(FILL)
end

function PANEL:SetEntity(entity)
	self.entity = entity
	self:SetTitle(PLUGIN:GetNodeName(entity))

	local Build = self.builders[entity:GetClass()]

	if (Build) then
		Build(self, entity)
	end

	self:AddNameEntry()

	if (PLUGIN:IsConnectable(entity) and PLUGIN:IsElectrician(LocalPlayer())) then
		self:AddWires()
	end
end

function PANEL:Send(action, value)
	SendAction(self.entity, action, value)
end

function PANEL:AddReading(phrase, GetValue, zoneFrom, zoneTo)
	local reading = self.content:Add("ixElectricalReading")
	reading:Setup(L(phrase), GetValue, zoneFrom, zoneTo)

	return reading
end

function PANEL:AddText(text, color)
	local label = self.content:Add("DLabel")
	label:Dock(TOP)
	label:DockMargin(0, 0, 0, 4)
	label:SetFont("ixSmallFont")
	label:SetTextColor(color or COLOR_TEXT)
	label:SetText(text)
	label:SetWrap(true)
	label:SetAutoStretchVertical(true)

	return label
end

-- Update runs all the time and can change the text or turn the button off.
function PANEL:AddButton(parent, action, value, Update, bClose)
	local button = (parent or self.content):Add("DButton")
	button:Dock(parent and RIGHT or TOP)
	button:DockMargin(parent and 4 or 0, 0, 0, parent and 0 or 4)
	button:SetTall(28)
	button:SetWide(90)

	local bAllowed = PLUGIN:CanUseAction(LocalPlayer(), self.entity, action)

	button.DoClick = function()
		self:Send(action, value)

		-- Anything that takes a while needs the player to keep looking at the machine
		if (bClose) then
			self:Remove()
		end
	end

	button.Think = function(this)
		local text, bEnabled = Update()
		bEnabled = bEnabled and bAllowed

		if (this:GetText() != text) then
			this:SetText(text)
		end

		if (this:IsEnabled() != bEnabled) then
			this:SetEnabled(bEnabled)
		end
	end

	return button
end

function PANEL:AddSlider(phrase, hint, action, value, maximum)
	local slider = self.content:Add("DNumSlider")
	slider:Dock(TOP)
	slider:DockMargin(6, 0, 0, 0)
	slider:SetText(L(phrase))
	slider:SetMinMax(0, maximum)
	slider:SetDecimals(0)
	slider:SetValue(value)

	local timerID = "ixElectrical" .. action

	slider.OnValueChanged = function(_, newValue)
		local entity = self.entity

		timer.Create(timerID, SEND_DELAY, 1, function()
			SendAction(entity, action, math.Round(newValue))
		end)
	end

	if (hint) then
		self:AddText(L(hint), COLOR_HINT)
	end

	return slider
end

function PANEL:AddRow()
	local row = self.content:Add("Panel")
	row:Dock(TOP)
	row:DockMargin(0, 0, 0, 4)
	row:SetTall(26)

	return row
end

function PANEL:AddNameEntry()
	local row = self:AddRow()
	row:DockMargin(0, 8, 0, 4)

	local entry = row:Add("DTextEntry")

	self:AddButton(row, "rename", nil, function()
		return L("powerUIRename"), true
	end).DoClick = function()
		self:Send("rename", entry:GetValue())
	end

	entry:Dock(FILL)
	entry:SetPlaceholderText(L("powerUILabel"))
	entry:SetValue(self.entity:GetLabel())
end

function PANEL:AddWires()
	self:AddButton(nil, "wire", nil, function()
		return L("powerUIWireNew"), true
	end, true)

	self.wireList = self.content:Add("Panel")
	self.wireList:Dock(TOP)
	self:UpdateWires()
end

function PANEL:UpdateWires()
	if (!self.wireList) then return end

	self.wireList:Clear()

	local index = self.entity:EntIndex()
	local count = 0

	for id, wire in SortedPairs(PLUGIN.wires) do
		local other = wire.a.index == index and wire.b or wire.b.index == index and wire.a

		if (!other) then continue end

		count = count + 1

		local row = self.wireList:Add("Panel")
		row:Dock(TOP)
		row:DockMargin(0, 0, 0, 4)
		row:SetTall(26)

		self:AddButton(row, "cut", id, function()
			return L("powerUIWireCut"), true
		end)

		if (wire.broken) then
			self:AddButton(row, "splice", id, function()
				return L("powerUIWireFix"), true
			end, true)
		end

		local label = row:Add("DLabel")
		label:Dock(FILL)
		label:SetFont("ixSmallFont")
		label:SetTextColor(wire.broken and COLOR_BAD or COLOR_TEXT)
		label:SetText(wire.broken and L("powerUIWireBroken", other.name) or other.name)
	end

	self.wireList:SetTall(count * 30)
end

function PANEL:Think()
	self.BaseClass.Think(self)

	if (!IsValid(self.entity) or !LocalPlayer():Alive() or !PLUGIN:IsInReach(LocalPlayer(), self.entity)) then
		self:Remove()
	end
end

local function Percent(value)
	return math.Round(value) .. "%", value / 100, value < 30 and COLOR_BAD or COLOR_GOOD
end

PANEL.builders = {}

function PANEL.builders.ix_power_reactor(self, entity)
	local maximum = PLUGIN.meltTemperature
	local optimalMin, optimalMax = PLUGIN.optimalMin, PLUGIN.optimalMax

	self:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)

	self:AddReading("powerUITemperature", function()
		local temperature = entity:GetTemperature()
		local bGood = temperature >= optimalMin and temperature <= optimalMax

		return math.Round(temperature) .. " °C", temperature / maximum,
			temperature > optimalMax and COLOR_BAD or bGood and COLOR_GOOD or COLOR_FILL
	end, optimalMin / maximum, optimalMax / maximum)

	self:AddReading("powerUIOutput", function()
		local output = entity:GetOutput()

		return math.Round(output) .. " kW", output / ix.config.Get("electricalReactorOutput")
	end)

	self:AddReading("powerUIDemand", function()
		return math.Round(entity:GetDemand()) .. " kW", entity:GetDemand() / ix.config.Get("electricalReactorOutput")
	end)

	self:AddReading("powerUICondition", function()
		return Percent(entity:GetCondition())
	end)

	self:AddSlider("powerUIControlRods", "powerUIControlRodsHint", "controlRods", entity:GetControlRods(), 100)
	self:AddSlider("powerUICoolant", "powerUICoolantHint", "coolant", entity:GetCoolant(), 100)

	self:AddButton(nil, "toggle", nil, function()
		return L(entity:GetEnabled() and "powerUIStop" or "powerUIStart"), true
	end)

	local function CanService()
		return !entity:GetEnabled() and entity:GetTemperature() <= PLUGIN.serviceTemperature
	end

	for i = 1, PLUGIN.rodSlots do
		local row = self:AddRow()

		-- Whether there is a rod decides what the button does, so it has its own click
		self:AddButton(row, nil, nil, function()
			return L(entity:GetFuel(i) < 0 and "powerUIRodInsert" or "powerUIRodRemove"), CanService()
		end).DoClick = function()
			self:Send(entity:GetFuel(i) < 0 and "insertRod" or "removeRod", i)
			self:Remove()
		end

		local reading = row:Add("ixElectricalReading")
		reading:Dock(FILL)
		reading:DockMargin(0, 0, 0, 0)
		reading:Setup(L("powerUIRod", i), function()
			local fuel = entity:GetFuel(i)

			if (fuel < 0) then
				return L("powerUIRodEmpty"), 0
			end

			return Percent(fuel)
		end)
	end

	self:AddButton(nil, "repair", nil, function()
		return L("powerUIRepair"), entity:GetCondition() < 100 and CanService()
	end, true)
end

function PANEL.builders.ix_power_battery(self, entity)
	self:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)

	self:AddReading("powerUICharge", function()
		return Percent(entity:GetCharge() / ix.config.Get("electricalBatteryCapacity") * 100)
	end)

	self:AddReading("powerUIFlow", function()
		return math.Round(entity:GetFlow()) .. " kW"
	end)

	self:AddReading("powerUICondition", function()
		return Percent(entity:GetCondition())
	end)

	self:AddButton(nil, "toggle", nil, function()
		return L(entity:GetEnabled() and "powerUISwitchOff" or "powerUISwitchOn"), true
	end)

	self:AddButton(nil, "repair", nil, function()
		return L("powerUIRepair"), entity:GetCondition() < 100
	end, true)
end

local REPAIR_PHRASES = {
	[PLUGIN.FAULT_NONE] = "powerUINoFault",
	[PLUGIN.FAULT_TRIPPED] = "powerUIReset",
	[PLUGIN.FAULT_FUSE] = "powerUIFuse",
	[PLUGIN.FAULT_LOOSE] = "powerUITighten"
}

function PANEL.builders.ix_power_junction(self, entity)
	self:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)

	self:AddReading("powerUILoad", function()
		local load = entity:GetLoad()

		return string.format("%d / %d kW", math.Round(load), PLUGIN.junctionCapacity), load / PLUGIN.junctionCapacity,
			load > PLUGIN.junctionCapacity * 0.8 and COLOR_BAD or COLOR_GOOD
	end)

	self:AddButton(nil, "toggle", nil, function()
		return L(entity:GetEnabled() and "powerUISwitchOff" or "powerUISwitchOn"), true
	end)

	self:AddButton(nil, "repair", nil, function()
		return L(REPAIR_PHRASES[entity:GetFault()]), entity:GetFault() != PLUGIN.FAULT_NONE
	end, true)

	self:AddButton(nil, "priority", nil, function()
		return L("powerUIPriority", L("powerUIPriority" .. entity:GetPriority())), true
	end)

	if (LocalPlayer():IsStaff()) then
		self:AddSlider("powerUILightRadius", nil, "lightRadius", entity:GetLightRadius(), 2048)
	end
end

-- Other departments add the panels of their machines to this, by class
PLUGIN.panelBuilders = PANEL.builders

vgui.Register("ixElectricalPanel", PANEL, "DFrame")

function PLUGIN:ElectricalWiresChanged()
	if (IsValid(ix.gui.electrical) and IsValid(ix.gui.electrical.entity)) then
		ix.gui.electrical:UpdateWires()
	end
end

net.Receive("ixElectricalOpen", function()
	local entity = net.ReadEntity()

	if (!IsValid(entity)) then return end

	if (IsValid(ix.gui.electrical)) then
		ix.gui.electrical:Remove()
	end

	ix.gui.electrical = vgui.Create("ixElectricalPanel")
	ix.gui.electrical:SetEntity(entity)
end)
