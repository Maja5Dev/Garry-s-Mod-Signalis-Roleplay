
local PANEL = {}

-- About how much of the window the transcription takes up
local TRANSCRIPTION_HEIGHT = 120

function PANEL:Init()
	self:SetSize(460, 350)
	self:SetTitle("Signal generator")
	self:SetDeleteOnClose(true)
end

function PANEL:AddSlider(text, limits, decimals, value, parent)
	local slider = (parent or self):Add("DNumSlider")
	slider:Dock(TOP)
	slider:DockMargin(4, 0, 4, 4)
	slider:SetText(text)
	slider:SetMinMax(limits.min, limits.max)
	slider:SetDecimals(decimals)
	slider:SetValue(value)

	return slider
end

-- Everything that is only for the number station, hidden while another recording is selected
function PANEL:AddNumberStation(settings)
	local limits = ix.numberStation.limits

	self.station = self:Add("Panel")
	self.station:Dock(TOP)

	local row = self.station:Add("Panel")
	row:Dock(TOP)
	row:DockMargin(4, 0, 4, 4)
	row:SetTall(24)

	self.numbers = row:Add("DTextEntry")
	self.numbers:Dock(FILL)
	self.numbers:SetPlaceholderText("Numbers to read, e.g. 3948 60179 24326")
	self.numbers:SetValue(settings and settings.numbers or "")
	self.numbers.AllowInput = function(this, char)
		return !char:find("^[%d ]$") or #this:GetValue() >= ix.numberStation.maxNumbers
	end

	local random = row:Add("DButton")
	random:Dock(RIGHT)
	random:DockMargin(4, 0, 0, 0)
	random:SetWide(80)
	random:SetText("Randomize")
	random.DoClick = function()
		local groups = {}

		for i = 1, 10 do
			groups[i] = string.format("%05d", math.random(0, 99999))
		end

		self.numbers:SetValue(table.concat(groups, " "))
	end

	self.voice = self.station:Add("DComboBox")
	self.voice:Dock(TOP)
	self.voice:DockMargin(4, 0, 4, 4)
	self.voice:SetSortItems(false)

	for _, voice in ipairs(ix.numberStation.voices) do
		self.voice:AddChoice(voice.name, voice.id, voice == (settings and settings.voice or ix.numberStation.voices[1]))
	end

	self.melody = self:AddSlider("Melody repeats", limits.melody, 0, settings and settings.melody or 3, self.station)
	self.repeats = self:AddSlider("Times each group is read", limits.repeats, 0, settings and settings.repeats or 2, self.station)

	self.station:SetTall(row:GetTall() + self.voice:GetTall() + self.melody:GetTall() + self.repeats:GetTall() + 16)
end

function PANEL:UpdateNumberStation()
	local _, recordingID = self.recording:GetSelected()
	local recording = ix.item.list["signal_generator"].recordings[recordingID]
	local isStation = recording and recording.bNumbers or false

	self.station:SetVisible(isStation)
	self.transcription:SetVisible(!isStation) -- number stations make their own
	self:SetTall(self.baseHeight + (isStation and self.station:GetTall() - TRANSCRIPTION_HEIGHT or 0))
	self:InvalidateLayout()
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
	local station = ix.numberStation.Parse(settings.sound)

	for id, recording in ipairs(item.recordings) do
		local isCurrent = recording.sound == settings.sound

		if (recording.bNumbers) then
			isCurrent = station != nil
		end

		self.recording:AddChoice(recording.name, id, isCurrent)

		if (isCurrent) then
			isCustom = false
		end
	end

	if (isAdmin or isCustom) then
		self.recording:AddChoice("Custom recording", 0, isCustom)
	end

	self:AddNumberStation(station)
	self.baseHeight = isAdmin and 420 or 350

	self.recording.OnSelect = function()
		self:UpdateNumberStation()
	end

	if (isAdmin) then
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
	self.transcription:SetPlaceholderText("Transcription shown on radios, leave empty to use the one of the recording")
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

	self:UpdateNumberStation()
	self:Center()
	self:MakePopup()
end

function PANEL:Save()
	local limits = ix.item.list["signal_generator"].limits
	local _, recordingID = self.recording:GetSelected()
	local _, voiceID = self.voice:GetSelected()

	if (self.station:IsVisible() and ix.numberStation.Normalize(self.numbers:GetValue()) == "") then
		LocalPlayer():Notify("The number station needs some numbers to read.")
		return
	end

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
		net.WriteString(self.numbers:GetValue():sub(1, ix.numberStation.maxNumbers))
		net.WriteUInt(math.Round(GetNumber(self.melody, ix.numberStation.limits.melody)), 4)
		net.WriteUInt(math.Round(GetNumber(self.repeats, ix.numberStation.limits.repeats)), 2)
		net.WriteString(voiceID)
	net.SendToServer()

	self:Close()
end

vgui.Register("ixSignalGenerator", PANEL, "DFrame")
