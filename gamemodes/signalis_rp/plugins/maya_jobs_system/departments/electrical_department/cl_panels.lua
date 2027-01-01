local PLUGIN = PLUGIN

local COLOR_BACK = Color(20, 20, 22, 220)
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

		surface.SetDrawColor(color or ix.config.Get("color"))
		surface.DrawRect(0, height - 5, width * math.Clamp(fraction, 0, 1), 5)
	end

	draw.SimpleText(self.name, "ixSmallFont", 6, height * 0.4, COLOR_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(text, "ixSmallFont", width - 6, height * 0.4, COLOR_TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("ixElectricalReading", PANEL, "Panel")

-- The inside of the reactor: the fuel rods in their water, and the control rods that are lowered between them.
local CORE_TALL = 200
local CORE_MARGIN = 10
local ROD_WIDTH = 30
local PELLETS = 10
local BUBBLES = 40

local COLOR_COLD = Color(70, 74, 78)
local COLOR_CHERENKOV = Color(70, 170, 255)
local COLOR_HOT = Color(255, 110, 40)
local COLOR_METAL = Color(120, 124, 126)
local COLOR_ROD = Color(38, 40, 43)

local gradientDown = Material("vgui/gradient-d")
local glow = Material("sprites/light_glow02_add")

PANEL = {}

function PANEL:Init()
	self:Dock(TOP)
	self:DockMargin(0, 0, 0, 4)
	self:SetTall(CORE_TALL)

	self.reactivity = 0
	self.rods = 100
	self.fuel = {}
	self.bubbles = {}

	for i = 1, BUBBLES do
		self.bubbles[i] = {x = math.Rand(0, 1), y = math.Rand(0, 1), size = math.random(1, 3), speed = math.Rand(0.6, 1.4)}
	end
end

-- Everything moves there slowly instead of jumping whenever the server sends new values
function PANEL:UpdateValues()
	local entity = self.entity
	local values = {enabled = entity:GetEnabled(), controlRods = entity:GetControlRods(), fuel = {}}

	for i = 1, PLUGIN.rodSlots do
		values.fuel[i] = entity:GetFuel(i)
		-- rods slide in from above and are pulled out again
		self.fuel[i] = math.Approach(self.fuel[i] or (values.fuel[i] >= 0 and 1 or 0), values.fuel[i] >= 0 and 1 or 0, FrameTime() * 1.5)
	end

	self.reactivity = Lerp(FrameTime() * 3, self.reactivity, PLUGIN:GetReactivity(values))
	self.rods = Lerp(FrameTime() * 3, self.rods, values.enabled and values.controlRods or 100)
end

function PANEL:DrawWater(x, y, w, h)
	local heat = math.Clamp(self.entity:GetTemperature() / PLUGIN.meltTemperature, 0, 1)

	surface.SetDrawColor(8 + 60 * heat, 26, 40 - 20 * heat)
	surface.DrawRect(x, y, w, h)

	surface.SetMaterial(gradientDown)
	surface.SetDrawColor(0, 0, 0, 160)
	surface.DrawTexturedRect(x, y, w, h)

	-- more flow and more heat make more of them
	local coolant = self.entity:GetCoolant() / 100
	local count = math.floor(BUBBLES * math.Clamp(coolant * 0.4 + heat * 0.8, 0, 1))

	for i = 1, count do
		local bubble = self.bubbles[i]
		bubble.y = bubble.y - FrameTime() * bubble.speed * (0.1 + coolant * 0.5)

		if (bubble.y < 0) then
			bubble.x, bubble.y = math.Rand(0, 1), 1
		end

		local sway = math.sin(RealTime() * 2 + i) * 2

		surface.SetDrawColor(170, 210, 230, 60)
		surface.DrawRect(x + bubble.x * (w - 6) + sway + 2, y + bubble.y * (h - 4), bubble.size, bubble.size)
	end
end

function PANEL:DrawFuelRod(i, x, y, h, color)
	local shown = self.fuel[i]

	-- the empty slot
	surface.SetDrawColor(COLOR_METAL.r, COLOR_METAL.g, COLOR_METAL.b, 60)
	surface.DrawOutlinedRect(x, y, ROD_WIDTH, h)

	if (shown <= 0) then return end

	local fuel = math.max(self.entity:GetFuel(i), 0)
	local top = y - (1 - shown) * h
	local power = fuel > 0 and self.reactivity or 0

	if (power > 0.01) then
		local size = ROD_WIDTH * 5
		local pulse = 0.85 + 0.15 * math.sin(RealTime() * 4 + i)

		surface.SetMaterial(glow)
		surface.SetDrawColor(color.r, color.g, color.b, 255 * math.min(power * 1.5, 1) * pulse)
		surface.DrawTexturedRect(x + ROD_WIDTH * 0.5 - size * 0.5, top - h * 0.2, size, h * 1.4)
	end

	surface.SetDrawColor(COLOR_ROD)
	surface.DrawRect(x, top, ROD_WIDTH, h)

	-- the pellets inside go dark from the top as the fuel is used up
	local tall = (h - 16) / PELLETS

	for pellet = 1, PELLETS do
		local left = math.Clamp(fuel / 100 * PELLETS - (PELLETS - pellet), 0, 1)
		local lit = left * (0.35 + 0.65 * power)

		surface.SetDrawColor(
			Lerp(lit, COLOR_COLD.r * 0.6, color.r),
			Lerp(lit, COLOR_COLD.g * 0.6, color.g),
			Lerp(lit, COLOR_COLD.b * 0.6, color.b)
		)
		surface.DrawRect(x + 6, top + 8 + (pellet - 1) * tall + 1, ROD_WIDTH - 12, tall - 2)
	end

	surface.SetDrawColor(COLOR_METAL)
	surface.DrawRect(x - 2, top, ROD_WIDTH + 4, 5)
	surface.DrawRect(x - 2, top + h - 5, ROD_WIDTH + 4, 5)
end

function PANEL:Paint(width, height)
	if (!IsValid(self.entity)) then return end

	self:UpdateValues()

	local entity = self.entity
	local bDestroyed = entity:GetCondition() <= 0
	local x, y = CORE_MARGIN, 24
	local w, h = width - CORE_MARGIN * 2, height - 48
	local heat = math.Clamp((entity:GetTemperature() - PLUGIN.optimalMax) / (PLUGIN.meltTemperature - PLUGIN.optimalMax), 0, 1)
	local color = Color(
		Lerp(heat, COLOR_CHERENKOV.r, COLOR_HOT.r),
		Lerp(heat, COLOR_CHERENKOV.g, COLOR_HOT.g),
		Lerp(heat, COLOR_CHERENKOV.b, COLOR_HOT.b)
	)

	surface.SetDrawColor(COLOR_BACK)
	surface.DrawRect(0, 0, width, height)

	self:DrawWater(x, y, w, h)

	-- nothing may stick out of the tank
	local screenX, screenY = self:LocalToScreen(x, y)
	render.SetScissorRect(screenX, screenY, screenX + w, screenY + h, true)

	local spacing = w / PLUGIN.rodSlots

	for i = 1, PLUGIN.rodSlots do
		self:DrawFuelRod(i, math.floor(x + spacing * (i - 0.5) - ROD_WIDTH * 0.5), y + 10, h - 20, color)
	end

	-- between the fuel rods and next to the walls
	for i = 0, PLUGIN.rodSlots do
		local rodX = math.Clamp(math.floor(x + spacing * i - 4), x + 2, x + w - 10)
		local tall = 8 + (h - 16) * self.rods / 100

		surface.SetDrawColor(COLOR_METAL)
		surface.DrawRect(rodX + 3, y, 2, tall)
		surface.SetDrawColor(COLOR_ROD)
		surface.DrawRect(rodX, y, 8, tall)
		surface.SetDrawColor(COLOR_METAL)
		surface.DrawRect(rodX, y + tall - 4, 8, 4)
	end

	render.SetScissorRect(0, 0, 0, 0, false)

	surface.SetDrawColor(COLOR_METAL)
	surface.DrawOutlinedRect(x - 1, y - 1, w + 2, h + 2)

	if (bDestroyed or heat > 0) then
		surface.SetDrawColor(COLOR_BAD.r, COLOR_BAD.g, COLOR_BAD.b, 40 + 40 * math.sin(RealTime() * 6))
		surface.DrawRect(x, y, w, h)
	end

	draw.SimpleText(L("powerUICoreRods", math.Round(entity:GetControlRods())), "ixSmallFont", x, 12, COLOR_HINT,
		TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local status = L("powerUICoreReactivity", math.Round(self.reactivity * 100))

	if (bDestroyed) then
		status = L("powerUICoreDestroyed")
	elseif (!entity:GetEnabled()) then
		status = L("powerUICoreScram")
	end

	draw.SimpleText(status, "ixSmallFont", x + w, 12, bDestroyed and COLOR_BAD or COLOR_TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	for i = 1, PLUGIN.rodSlots do
		local fuel = entity:GetFuel(i)

		draw.SimpleText(fuel < 0 and "-" or string.format("%.1f%%", fuel), "ixSmallFont", x + spacing * (i - 0.5), height - 12,
			fuel < 0 and COLOR_HINT or COLOR_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

vgui.Register("ixReactorCore", PANEL, "Panel")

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

	self:AddAdminControls()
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

-- For the condition of reactors, batteries and gas tanks
function PANEL:AddRepairButton(CanRepair)
	self:AddButton(nil, "repair", nil, function()
		local bOff = ix.config.Get("electricalNoManualRepair")

		return L(bOff and "powerUINoManualRepair" or "powerUIRepair"), !bOff and CanRepair()
	end, true)
end

-- Admins can change the state of a machine directly, no matter what the configs say about repairs
function PANEL:AddAdminControls()
	local entity = self.entity
	local bCondition, faults = PLUGIN:HasCondition(entity), PLUGIN:GetFaultPhrases(entity)

	if (!LocalPlayer():IsAdmin() or !(bCondition or faults)) then return end

	self:AddText(L("powerUIAdmin"), COLOR_BAD):DockMargin(0, 8, 0, 4)

	if (bCondition) then
		self:AddSlider("powerUIAdminCondition", nil, "adminCondition", entity:GetCondition(), 100)
	end

	if (entity.filterItem) then
		self:AddSlider("powerUIAdminFilter", nil, "adminFilter", entity:GetFilter(), 100)
	end

	if (!faults) then return end

	for i, phrase in ipairs(faults) do
		self:AddButton(nil, "adminFault", i, function()
			return L("powerUIAdminFault", L(phrase)), entity:GetFault() != i
		end)
	end

	self:AddButton(nil, "adminFault", 0, function()
		return L("powerUIAdminFix"), entity:GetFault() != 0
	end)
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

	self:SetTall(math.min(ScrH() - 80, 900))
	self:Center()

	self.content:Add("ixReactorCore").entity = entity

	self:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)

	self:AddReading("powerUITemperature", function()
		local temperature = entity:GetTemperature()
		local bGood = temperature >= optimalMin and temperature <= optimalMax

		return math.Round(temperature) .. " °C", temperature / maximum,
			temperature > optimalMax and COLOR_BAD or bGood and COLOR_GOOD or nil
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

	self:AddReading("powerUICore", function()
		local time = entity:GetUnstableTime()

		if (time <= 0) then
			return L(entity:GetCondition() > 0 and "powerUICoreStable" or "powerUICoreBroken")
		end

		return L("powerUICoreUnstable", string.ToMinutesSeconds(time)),
			math.min(1, time / math.max(1, ix.config.Get("electricalMeltdownTime") * 60)), COLOR_BAD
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

			local text = string.format("%.1f%%", fuel)
			local reaction = 1 - entity:GetControlRods() / 100

			if (entity:GetEnabled() and fuel > 0) then
				if (entity:GetFuelPaused()) then
					text = L("powerUIRodPaused", text)
				elseif (reaction > 0) then
					text = L("powerUIRodTime", text, string.NiceTime(fuel / 100 * ix.config.Get("electricalFuelTime") * 60 / reaction))
				end
			end

			return text, fuel / 100, fuel < 30 and COLOR_BAD or COLOR_GOOD
		end)
	end

	self:AddRepairButton(function()
		return entity:GetCondition() < 100 and CanService()
	end)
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

	self:AddRepairButton(function()
		return entity:GetCondition() < 100
	end)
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

function PANEL.builders.ix_power_alarm(self, entity)
	self:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)

	self:AddButton(nil, "toggle", nil, function()
		return L(entity:GetEnabled() and "powerUIAlarmOff" or "powerUIAlarmOn"), true
	end)

	self:AddButton(nil, "all", nil, function()
		return L(entity:GetEnabled() and "powerUIAlarmAllOff" or "powerUIAlarmAllOn"), true
	end)

	self:AddButton(nil, "automatic", nil, function()
		return L(entity:GetAutomatic() and "powerUIAlarmAutomatic" or "powerUIAlarmManual"), true
	end)

	self:AddButton(nil, "sound", nil, function()
		return L("powerUIAlarmSound", L("powerUIAlarmSound" .. entity:GetAlarmSound())), true
	end)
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
