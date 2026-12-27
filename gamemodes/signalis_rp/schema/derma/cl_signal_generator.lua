
local PANEL = {}

function PANEL:Init()
	self:SetSize(460, 350)
	self:SetTitle("Signal generator")
	self:SetDeleteOnClose(true)
end

function PANEL:AddSlider(text, limits, decimals, value)
	local slider = self:Add("DNumSlider")
	slider:Dock(TOP)
	slider:DockMargin(4, 0, 4, 4)
	slider:SetText(text)
	slider:SetMinMax(limits.min, limits.max)
	slider:SetDecimals(decimals)
	slider:SetValue(value)

	return slider
end

function PANEL:Setup(itemID, settings)
	local item = ix.item.list["signal_generator"]
	local isAdmin = LocalPlayer():IsAdmin()

	self.itemID = itemID

	self.frequency = self:AddSlider("Frequency", item.limits.frequency, 0, settings.frequency)
	self.strength = self:AddSlider("Strength", item.limits.strength, 2, settings.strength)
	self.range = self:AddSlider("Range", item.limits.range, 0, settings.range)

	self.burst = self:Add("DCheckBoxLabel")
	self.burst:Dock(TOP)
	self.burst:DockMargin(4, 0, 4, 8)
	self.burst:SetText("Burst signal")
	self.burst:SetChecked(settings.burst)

	self.recording = self:Add("DComboBox")
	self.recording:Dock(TOP)
	self.recording:DockMargin(4, 0, 4, 4)
	self.recording:SetSortItems(false)

	local isCustom = true

	for id, recording in ipairs(item.recordings) do
		local isCurrent = recording.sound == settings.sound

		self.recording:AddChoice(recording.name, id, isCurrent)

		if (isCurrent) then
			isCustom = false
		end
	end

	if (isAdmin or isCustom) then
		self.recording:AddChoice("Custom recording", 0, isCustom)
	end

	if (isAdmin) then
		self:SetTall(420)

		self.customSound = self:Add("DTextEntry")
		self.customSound:Dock(TOP)
		self.customSound:DockMargin(4, 0, 4, 4)
		self.customSound:SetPlaceholderText("Custom recording, e.g. sound/folder/file.mp3")
		self.customSound:SetValue(isCustom and settings.sound or "")

		self.customLength = self:AddSlider("Custom length (seconds)", item.limits.length, 0, settings.length)
	end

	self.transcription = self:Add("DTextEntry")
	self.transcription:Dock(FILL)
	self.transcription:DockMargin(4, 0, 4, 0)
	self.transcription:SetMultiline(true)
	self.transcription:SetPlaceholderText("Transcription shown on radios")
	self.transcription:SetValue(settings.transcription)
	self.transcription.AllowInput = function(this, char)
		return #this:GetValue() + #char > item.maxTranscription
	end

	local save = self:Add("DButton")
	save:Dock(BOTTOM)
	save:DockMargin(4, 4, 4, 4)
	save:SetText("Save")
	save.DoClick = function()
		self:Save()
	end

	self:Center()
	self:MakePopup()
end

function PANEL:Save()
	local limits = ix.item.list["signal_generator"].limits
	local _, recordingID = self.recording:GetSelected()

	-- Typing in a slider's text box can go past its limits
	local function GetNumber(slider, limit)
		return math.Clamp(slider:GetValue(), limit.min, limit.max)
	end

	net.Start("ixSignalGeneratorSave")
		net.WriteUInt(self.itemID, 32)
		net.WriteUInt(math.Round(GetNumber(self.frequency, limits.frequency)), 18)
		net.WriteFloat(GetNumber(self.strength, limits.strength))
		net.WriteUInt(math.Round(GetNumber(self.range, limits.range)), 16)
		net.WriteBool(self.burst:GetChecked())
		net.WriteUInt(recordingID or 0, 8)
		net.WriteString(self.customSound and self.customSound:GetValue() or "")
		net.WriteFloat(self.customLength and GetNumber(self.customLength, limits.length) or 0)
		net.WriteString(self.transcription:GetValue())
	net.SendToServer()

	self:Close()
end

vgui.Register("ixSignalGenerator", PANEL, "DFrame")
