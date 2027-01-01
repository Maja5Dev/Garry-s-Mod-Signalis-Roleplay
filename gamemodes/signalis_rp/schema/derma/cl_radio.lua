
local PANEL = {}

local sound_switch = "eternalis/signalis_ui/radio_switch.wav"
local sound_static = "sound/eternalis/signalis_radio/tcp_random_radio_static.mp3"

local static_enabled = false

local signals = {
    /*
	{
		frequency = 84000,
		snd = "sound/eternalis/signalis_radio/tcp_d1_12_three_note_odditiy_irdial.mp3",
		length = 245,
		is_burst = true,

		--snd = "sound/testTrack.wav",
		--length = 23,

		strength = 0.7,
		pos = Vector(203.994431, 4891.487793, -6245.80566),
		posMaxDistance = 10000
	},
    */
	/*
	{
		frequency = 190000,
		snd = "sound/eternalis/signalis_radio/tcp_d1_01_the_swedish_rhapsody_irdial.mp3",
		length = 454,

		strength = 0.7,
		pos = Vector(1241.349365, 5154.740723, -6324.580566),
		posMaxDistance = 20000
	}
	*/
}

local radioColor = Color(204, 53, 0, 255)

local enabled = false
local frequency = 160000
local freqIncreaseAmount = 100
local nextToggle = 0

local volume_steps = 10
local volume = math.Clamp(math.Round(cookie.GetNumber("signalisRadioVolume", volume_steps)), 0, volume_steps)

local lastSignalDistance = nil

local loopedStaticSound = nil
local nextChangeVolume = 0
local nextStaticSoundPlay = 0

function GetAllSignals()
    local list = {}

    -- hardcoded ones, not copied because they keep track of their own sound
    for _, v in ipairs(signals) do
        list[#list + 1] = v
    end

    for _, ent in ipairs(ents.FindByClass("signalis_radio_signal")) do
        if ent.GetSignal then
            list[#list + 1] = ent:GetSignal()
        end
    end

    -- anything else that broadcasts: {frequency, snd, length, strength, pos, posMaxDistance, transcription}
    -- the same table has to be added every time, it keeps track of its own sound
    hook.Run("GetRadioSignals", list)

    return list
end

local function KillAllSounds()
    if static_enabled and IsValid(loopedStaticSound) then
        loopedStaticSound:SetVolume(0)
        loopedStaticSound:Stop()
        loopedStaticSound = nil
    end

	for k,v in pairs(GetAllSignals()) do
		if v.sound != nil and IsValid(v.sound) then
			v.sound:SetVolume(0)
			v.signalPaused = true
		end
	end
end

local closestSignalFrame, closestSignalFrequency, closestSignalResult

-- The signal nearest to the tuned frequency, out of those that reach the player
-- Every part of the radio asks for it when it's drawn, so it's only searched for once per frame
function GetClosestSignal()
	local frame = FrameNumber()

	if closestSignalFrame == frame and closestSignalFrequency == frequency then
		return closestSignalResult
	end

	local closestSignal, closestDistance
	local playerPos = LocalPlayer():GetPos()

	for _, v in ipairs(GetAllSignals()) do
		local freqDist = math.abs(frequency - v.frequency)

		if playerPos:Distance(v.pos) < v.posMaxDistance and (closestDistance == nil or freqDist < closestDistance) then
			closestSignal = v
			closestDistance = freqDist
		end
	end

	closestSignalFrame, closestSignalFrequency, closestSignalResult = frame, frequency, closestSignal

	return closestSignal
end

local function GetSignalVolume(sig, freqDist, posDist)
    if not (sig.posMaxDistance and sig.strength and freqDist and posDist) then
        PrintTable(sig)
        print("freqDist", freqDist, "posDist", posDist)
        return 0
    end

    -- range at which it's fully inaudible
    local maxDist = sig.posMaxDistance

    -- 1 at the source, 0 at max range
    local posFactor = 1 - math.Clamp(posDist / maxDist, 0, 1)
    posFactor = posFactor ^ 2                   -- curve: ^1 = linear, ^2 = drops fast then tails off

    -- 1 when perfectly tuned, 0 at 25000 off
    local freqFactor = 1 - math.Clamp(freqDist / 25000, 0, 1)

    return sig.strength * posFactor * freqFactor
end

-- The buttons change it every frame while they're held, the server only needs to know where it ends up
local pendingFrequencies = {}

local function sendFrequency(invID, frequency)
	local bWaiting = pendingFrequencies[invID] != nil

	pendingFrequencies[invID] = frequency

	if bWaiting then return end

	timer.Simple(0.1, function()
		net.Start("ixRadioFrequency")
			net.WriteUInt(invID, 18)
			net.WriteUInt(pendingFrequencies[invID], 18)
		net.SendToServer()

		pendingFrequencies[invID] = nil
	end)
end

local function frequencyChanged(panel, frequency)
	if IsValid(panel) and isnumber(panel.index) then
		local character = LocalPlayer():GetCharacter()
		if character then
			local inventory = character:GetInventory()
			if inventory then
				local items = inventory:GetItemsByUniqueID("module_radio", true)
				if items then
					for k,v in pairs(items) do
						if v.invID == panel.index then
							sendFrequency(v.invID, frequency)
							return
						end
					end
				end
			end
		end
	end
end

local function setEnabledAndFrequency(panel, enabled, frequency)
	if IsValid(panel) and isnumber(panel.index) then
		local character = LocalPlayer():GetCharacter()
		if character then
			local inventory = character:GetInventory()
			if inventory then
				local items = inventory:GetItemsByUniqueID("module_radio", true)
				if items then
					for k,v in pairs(items) do
						if v.invID == panel.index then
							net.Start("ixRadioEnabled")
								net.WriteUInt(v.invID, 18)
								net.WriteUInt(frequency, 18)
								net.WriteBool(enabled)
							net.SendToServer()
							return
						end
					end
				end
			end
		end
	end
end

local function WhileRadioRunning()
	if enabled then
		-- If we have a static sound and its not looping, and it has ended, then stop it
		if static_enabled and (IsValid(loopedStaticSound) and !loopedStaticSound:IsLooping() and nextStaticSoundPlay < CurTime()) then
			loopedStaticSound:Stop()
			loopedStaticSound = nil
		end

		-- If there is no static sound, play it
        if static_enabled and !IsValid(loopedStaticSound) then
			sound.PlayFile(sound_static, "noplay", function(station, errCode, errStr)
				if IsValid(station) then
					loopedStaticSound = station
					station:Play()
					nextStaticSoundPlay = CurTime() + 73
				end
			end)
        end

        local doUpdate = nextChangeVolume < CurTime()

        if doUpdate then
            nextChangeVolume = CurTime() + 0.02
        end

		local playerPos = LocalPlayer():GetPos()

		for _, v in ipairs(GetAllSignals()) do
			local freqDist = math.abs(frequency - v.frequency)

			local posDist = playerPos:Distance(v.pos)
			local posMaxDist = v.posMaxDistance
			
			-- If we have a sound and its too far away, stop it
			if IsValid(v.sound) and (freqDist > 25000 or posDist > posMaxDist) then
				v.sound:SetVolume(0, 0)
				v.signalPaused = true
				v.lastDistance = nil
			end

			if freqDist < 40000 and posDist < posMaxDist then
				v.lastDistance = freqDist

				if doUpdate then
					local intensity = math.Clamp(freqDist / 40000, 0.05, 1)

					-- Update volume of looped static
					if static_enabled and IsValid(loopedStaticSound) then
						loopedStaticSound:SetVolume(math.Clamp(intensity, 0.1, 1) * volume / volume_steps, 0)
					end

					if freqDist < 25000 then
						-- If the recording has ended, remove it so it gets played from the start again
						if IsValid(v.sound) and v.sound:GetState() == GMOD_CHANNEL_STOPPED then
							v.sound:Stop()
							v.sound = nil
						end

						if !IsValid(v.sound) then
							-- If the sound is not playing, play it, but only once as it takes a moment to load
							if !v.soundLoading then
								v.soundLoading = true

								sound.PlayFile(ix.numberStation.GetFile(v.snd), "noplay", function(station, errCode, errStr)
									v.soundLoading = false

									if IsValid(station) then
										-- The radio or the signal could have been turned off in the meantime
										if !enabled or v.removed then
											station:Stop()
											return
										end

										v.sound = station
										station:SetVolume(0) -- the right volume gets set on the next update
										station:Play()
	                                else
	                                    print("Error playing sound!", errCode, errStr)
	                                end
								end)
							end
						else
							-- If the sound is paused, play it
							if IsValid(v.sound) and v.sound:GetState() == GMOD_CHANNEL_PAUSED then
								v.sound:Play()
							end
						end

						-- If the sound is playing, set the volume
                        if IsValid(v.sound) then
                            v.sound:SetVolume(GetSignalVolume(v, freqDist, posDist) * volume / volume_steps, 0)
                        end
					end
				end
			end
		end
	end
end

local last5FFTs = {}
local nextFFT = 0
local recombinedFFTs = nil

local function addAndCalculateLast5FFTs(fftData)
    -- Add the new FFT data to the end of the table
    table.insert(last5FFTs, fftData)
    
    if #last5FFTs > 5 then
        table.remove(last5FFTs, 1)
    end

	local combinedFFTs = {}
	for k,v in pairs(last5FFTs) do
		for i=1, 22 do
			if combinedFFTs[i] == nil then
				combinedFFTs[i] = 0
			end
			combinedFFTs[i] = combinedFFTs[i] + v[i]
		end
	end

	for i=1, 22 do
		if combinedFFTs[i] != nil then
			combinedFFTs[i] = combinedFFTs[i] / #last5FFTs
		end
	end

	return combinedFFTs
end

local function DrawOutsideRadio()
	if enabled then
	end
end

local receivedSignal = 0

local transcription_padding = 12
local transcription_line_height = 25 -- the font has a lot of empty space above the letters
local transcription_letter_time = 1 -- seconds of the recording that every letter takes
local transcription_empty_text = "「NO DATA FEED」"
local transcription_empty_color = Color(70, 70, 70, 255)
local transcription_cursor_width = 12
local transcription_cursor_height = 24
local transcription_clear_range = 500 -- how far off the frequency can be with the text still perfectly readable
local transcription_max_range = 10000 -- how far off the frequency can be before nothing is transcribed

local transcription_signal = nil
local transcription_sound = nil
local transcription_from = 0 -- the time in the recording since which it is being received
local transcription_text = nil
local transcription_width = 0
local transcription_lines_from = 0
local transcription_lines = {}

-- 1 when every character is readable, 0 when nothing is
local function GetTranscriptionQuality(sig)
	local freqDist = math.abs(frequency - sig.frequency)
	local freqQuality = 1 - math.Clamp((freqDist - transcription_clear_range) / (transcription_max_range - transcription_clear_range), 0, 1)

	-- Only the outer third of the signal's range makes the text worse
	local posDist = LocalPlayer():GetPos():Distance(sig.pos)
	local posQuality = math.Clamp((1 - posDist / sig.posMaxDistance) * 3, 0, 1)

	return freqQuality * posQuality
end

-- "75.5" or "1:15.5" to seconds
local function ParseTime(text)
	local minutes, seconds = text:match("^(%d+):(%d+%.?%d*)$")

	if minutes then
		return tonumber(minutes) * 60 + tonumber(seconds)
	end

	return tonumber(text)
end

-- Gives every character the time in the recording at which it is heard.
-- Letters come one after another every second, markers change when they do:
-- {75} or {1:15} makes the next letter come at that time of the recording
-- {75-80} spreads the letters until the next marker evenly over that time
local function ParseTranscription(text)
	local chars = {}
	local time = 0
	local letterTime = transcription_letter_time

	-- The property editor only has a single line, so \n typed in it is a line break
	text = utf8.force(text):gsub("\\n", "\n")

	local pos = 1

	while pos <= #text do
		local from, to, nextPos = text:match("^{([%d%.:]+)%-?([%d%.:]*)}()", pos)
		local startTime = from and ParseTime(from)

		if startTime then
			local endTime = ParseTime(to)

			time = startTime
			letterTime = transcription_letter_time

			if endTime then
				local letters = text:match("^[^{]*", nextPos):gsub("%s", "")

				letterTime = math.max(endTime - startTime, 0) / math.max(utf8.len(letters) or 1, 1)
			end

			pos = nextPos
		else
			local char = text:match("^[%z\1-\127\194-\244][\128-\191]*", pos)

			chars[#chars + 1] = {char = char, time = time}

			-- Spaces and line breaks aren't heard, so they don't take any time
			if !char:find("^%s$") then
				time = time + letterTime
			end

			pos = pos + #char
		end
	end

	return chars
end

-- Forgets everything that was received, for when the signal is lost
local function ResetTranscription()
	transcription_signal = nil
	transcription_sound = nil
	transcription_from = 0
end

-- Keeps track of since when the recording is being received, returns its current time
local function UpdateReception(sig)
	if transcription_signal != sig then
		ResetTranscription()
		transcription_signal = sig

		-- Tuned in while it was already playing, everything before that was missed
		if IsValid(sig.sound) then
			transcription_sound = sig.sound
			transcription_from = sig.sound:GetTime()
		end
	end

	-- It is loading, either for the first time or to play again
	if !IsValid(sig.sound) then return end

	-- The recording started playing again, so the text starts again too
	if transcription_sound != sig.sound then
		transcription_sound = sig.sound
		transcription_from = 0
	end

	return sig.sound:GetTime()
end

local transcription_time = nil -- where the recording is right now, nil while nothing is being received

-- Runs the whole time the radio is on, so nothing is missed while the menu is closed
local function TrackReception()
	local signal = GetClosestSignal()

	if signal and GetTranscriptionQuality(signal) > 0 then
		transcription_time = UpdateReception(signal)
	else
		ResetTranscription()
		transcription_time = nil
	end
end

-- Splits the text into lines again when it, the space for it, or the start of the reception changes
local function UpdateTranscription(text, width)
	if transcription_text == text and transcription_width == width and transcription_lines_from == transcription_from then return end

	transcription_lines_from = transcription_from

	transcription_text = text
	transcription_width = width
	transcription_lines = {}

	surface.SetFont("SignalisRadioTranscription")

	local line, lineText = {}, ""
	local word, wordText = {}, ""

	local function NewLine()
		transcription_lines[#transcription_lines + 1] = line
		line, lineText = {}, ""
	end

	local function AddWord()
		if #line > 0 and surface.GetTextSize(lineText .. wordText) > width then
			NewLine()
		end

		for _, v in ipairs(word) do
			-- Only happens when the word is longer than an entire line
			if #line > 0 and surface.GetTextSize(lineText .. v.char) > width then
				NewLine()
			end

			line[#line + 1] = v
			lineText = lineText .. v.char
		end

		word, wordText = {}, ""
	end

	for _, v in ipairs(ParseTranscription(text)) do
		if v.time < transcription_from then continue end

		if v.char == "\n" then
			AddWord()

			-- No empty lines before the first letter
			if #line > 0 or #transcription_lines > 0 then
				NewLine()
			end
		elseif v.char:find("^%s$") then
			AddWord()

			if #line > 0 then
				line[#line + 1] = v
				lineText = lineText .. v.char
			end
		else
			word[#word + 1] = v
			wordText = wordText .. v.char
		end
	end

	AddWord()
	NewLine()
end

-- A number from 0 to 1 that is always the same for the same seed, so lost characters don't jump around every frame
local function StableRandom(seed)
	return (math.sin(seed * 12.9898) * 43758.5453) % 1
end

-- What GetReceivedLines returned last, which stays the same until the next letter is heard
local received_source, received_lines, received_last_time
local received_from, received_until = 0, 0

-- The lines heard until the given time of the recording
-- Also returns the time of the latest letter
local function GetReceivedLines(time)
	if received_source == transcription_lines and time >= received_from and time < received_until then
		return received_lines, received_last_time
	end

	local received = {}
	local lastTime = 0
	local from = -math.huge -- the latest time of all letters so far, markers can also go back

	local function Remember(untilTime)
		received_source, received_lines, received_last_time = transcription_lines, received, lastTime
		received_from, received_until = from, untilTime

		return received, lastTime
	end

	for _, line in ipairs(transcription_lines) do
		local chars = {}

		for i, v in ipairs(line) do
			if v.time > time then
				if i > 1 then
					received[#received + 1] = table.concat(chars)
				end

				return Remember(v.time)
			end

			lastTime = v.time
			from = math.max(from, v.time)
			chars[i] = v.char
		end

		received[#received + 1] = table.concat(chars)
	end

	return Remember(math.huge)
end

local frequencyTextEntry = nil

-- The panel shows it in KHz
local function FormatFrequency(value)
	return string.format("%.1f", value / 1000)
end

local function UpdateFrequencyText()
	if IsValid(frequencyTextEntry) then
		frequencyTextEntry:SetText(FormatFrequency(frequency))
	end
end

local function SetRunning(bEnabled)
	enabled = bEnabled
	surface.PlaySound(sound_switch)

	if !enabled then
		KillAllSounds()
		ResetTranscription()
		hook.Remove("Tick", "SignalisRadioTick")
		hook.Remove("Tick", "SignalisRadioReception")
		hook.Remove("HUDPaint", "SignalisRadioDrawOutside")
	else
		hook.Add("Tick", "SignalisRadioTick", WhileRadioRunning)
		hook.Add("Tick", "SignalisRadioReception", TrackReception)
		hook.Add("HUDPaint", "SignalisRadioDrawOutside", DrawOutsideRadio)
	end

	if IsValid(frequencyTextEntry) then
		frequencyTextEntry:SetDisabled(!enabled)
	end
end

-- The equipped module, for tuning it without the panel
ix.radioModule = ix.radioModule or {}

local function GetEquippedModule()
	local character = LocalPlayer():GetCharacter()
	local inventory = character and character:GetInventory()

	if !inventory then return end

	for _, v in pairs(inventory:GetItemsByUniqueID("module_radio", true)) do
		if v:GetData("equip") then
			return v
		end
	end
end

-- Returns if there is one, if it's on, and its frequency
function ix.radioModule.GetState()
	local item = GetEquippedModule()

	-- another module, or one that was switched off by the server, isn't on just because the panel says so
	return item != nil, enabled and item != nil and item:GetData("enabled") == true, frequency
end

local nextEnable = 0

-- Turns it on if it's off
function ix.radioModule.Tune(newFrequency)
	local item = GetEquippedModule()

	if !item then return end

	frequency = math.Clamp(math.Round(newFrequency), 50000, 250000)

	if !enabled or (!item:GetData("enabled") and nextEnable < CurTime()) then
		nextEnable = CurTime() + 0.5

		if !enabled then
			SetRunning(true)
		end

		net.Start("ixRadioEnabled")
			net.WriteUInt(item.invID, 18)
			net.WriteUInt(frequency, 18)
			net.WriteBool(true)
		net.SendToServer()

		return
	end

	UpdateFrequencyText()

	sendFrequency(item.invID, frequency)
end

-- The look of the panel, in pixels
local panel_width, panel_height = 292, 487
local header_height = 36
local scale_x, scale_width = 36, 220 -- where the line of the frequency scale is inside of the panel
local min_frequency, max_frequency = 50000, 250000
local color_line = Color(78, 78, 78)
local color_text = Color(170, 170, 170)
local color_grid = Color(38, 38, 38)

local function DrawBorder(x, y, w, h)
	surface.SetDrawColor(color_line)
	surface.DrawOutlinedRect(x, y, w, h, 2)
end

local function DrawCentered(text, font, x, y, color)
	draw.SimpleText(text, font, x, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-- Filled with orange when it's on, only a border when it's off
local function DrawCell(w, h, text, bLit, bHovered, font)
	if bLit then
		surface.SetDrawColor(radioColor)
		surface.DrawRect(0, 0, w, h)
	else
		DrawBorder(0, 0, w, h)
	end

	DrawCentered(text, font or "SignalisRadioText", w / 2, h / 2, bLit and color_black or bHovered and color_white or color_text)
end

-- Used by everything in the panel that tunes the radio
local function SetFrequency(panel, newFrequency)
	newFrequency = math.Clamp(math.Round(newFrequency), min_frequency, max_frequency)

	if newFrequency != frequency then
		frequency = newFrequency
		frequencyChanged(panel, frequency)
	end

	UpdateFrequencyText()
end

-- The signal that's close enough to the tuned frequency to show up on the panel
local function GetVisibleSignal()
	local signal = enabled and GetClosestSignal()

	if signal and signal.lastDistance and signal.lastDistance < 30000 then
		return signal
	end
end

function PANEL:Init()
	self:SetSize(panel_width, panel_height)
	self:SetPos(4, 4)
	self:SetTitle("")
	self:ParentToHUD()
	self:SetDeleteOnClose(true)
	self:SetMouseInputEnabled(true)

	self.btnMaxim:SetVisible(false)
	self.btnMinim:SetVisible(false)

	self.btnClose.Paint = function(this, w, h)
		DrawCentered("X", "SignalisRadioText", w / 2, h / 2, this:IsHovered() and color_white or color_black)
	end

	self:AddFrequency()
	self:AddScale()

	local power = self:Add("DButton")
	power:SetText("")
	power:SetPos(12, 203)
	power:SetSize(130, 30)
	power.DoClick = function()
		if nextToggle < CurTime() then
			SetRunning(!enabled)
			nextToggle = CurTime() + 0.2

			setEnabledAndFrequency(self, enabled, frequency)
		end
	end
	power.Paint = function(this, w, h)
		DrawCell(w, h, "POWER", enabled, this:IsHovered(), "SignalisRadioBig")
	end

	self:AddLamp("SIGNAL", 12, 239, function()
		return GetVisibleSignal() and receivedSignal > CurTime()
	end)

	self:AddLamp("DATA", 12, 281, function()
		return GetVisibleSignal()
	end)

	self:AddLamp("BURST", 150, 281, function()
		local signal = GetVisibleSignal()

		return signal and signal.is_burst
	end)

	self:AddSpectrum()
	self:AddVolume()
	self:AddTranscription()
end

-- The title and the other buttons of the frame aren't used
function PANEL:ShowCloseButton(bShow)
	self.btnClose:SetVisible(bShow)
end

function PANEL:PerformLayout(w, h)
	self.btnClose:SetPos(w - header_height, 0)
	self.btnClose:SetSize(header_height, header_height)
end

function PANEL:Paint(w, h)
	local ui = Schema.ui

	ui.DrawFill(0, 0, w, h, ui.black, 16, 0.97)

	ui.DrawHeader(w, header_height, "RADIO", radioColor, w - header_height, "SignalisRadioBig")

	ui.DrawOutline(0, 0, w, h, radioColor, 16)
end

-- A light that shows what is being received, looks like the buttons
function PANEL:AddLamp(text, x, y, isLit)
	local lamp = self:Add("DPanel")
	lamp:SetPos(x, y)
	lamp:SetSize(130, 30)
	lamp:SetMouseInputEnabled(false)
	lamp.Paint = function(this, w, h)
		DrawCell(w, h, text, isLit())
	end
end

function PANEL:AddFrequency()
	local entry = self:Add("DTextEntry")
	entry:SetPos(50, 49)
	entry:SetSize(192, 84)
	entry:SetFont("SignalisRadioFrequency")
	entry:SetNumeric(true)
	entry:SetMultiline(false)
	entry:SetPaintBackground(false)
	entry:SetDisabled(!enabled)

	entry.OnValueChange = function(this, value)
		-- it's also called when nothing was typed, the text is less precise than the frequency
		if value == FormatFrequency(frequency) then return end

		local number = tonumber(value)

		if number then
			-- 179.5 and 179500 are the same
			SetFrequency(self, number < 1000 and number * 1000 or number)
		else
			UpdateFrequencyText()
		end
	end

	entry.Paint = function(this, w, h)
		local text = this:GetText()

		DrawBorder(0, 0, w, h)
		DrawCentered(text, "SignalisRadioFrequency", w / 2, h / 2, enabled and radioColor or color_line)

		if enabled and this:HasFocus() and CurTime() % 1 < 0.5 then
			surface.SetFont("SignalisRadioFrequency")

			local textWidth = surface.GetTextSize(text)
			local caretX = surface.GetTextSize(text:sub(1, this:GetCaretPos()))

			surface.SetDrawColor(color_white)
			surface.DrawRect((w - textWidth) / 2 + caretX, h / 2 - 20, 2, 40)
		end
	end

	frequencyTextEntry = entry
	UpdateFrequencyText()
end

-- The arrows are for small steps, clicking or dragging on the scale goes right to a frequency
function PANEL:AddScale()
	local function AddArrow(text, x, amount)
		local arrow = self:Add("DButton")
		arrow:SetText("")
		arrow:SetPos(x, 160)
		arrow:SetSize(24, 32)
		arrow.Think = function(this)
			if enabled and this:IsDown() then
				SetFrequency(self, frequency + amount)
			end
		end
		arrow.Paint = function(this, w, h)
			DrawCentered(text, "SignalisRadioBig", w / 2, h / 2, !enabled and color_line or this:IsHovered() and color_white or radioColor)
		end
	end

	AddArrow("<", 6, -freqIncreaseAmount)
	AddArrow(">", panel_width - 30, freqIncreaseAmount)

	-- a bit wider than the line, for the numbers and the marker at its ends
	local margin = 6
	local scale = self:Add("DButton")
	scale:SetText("")
	scale:SetPos(scale_x - margin, 140)
	scale:SetSize(scale_width + margin * 2, 54)
	scale.Think = function(this)
		if enabled and this:IsDown() then
			local fraction = math.Clamp((this:ScreenToLocal(gui.MouseX(), 0) - margin) / scale_width, 0, 1)

			SetFrequency(self, math.Round(Lerp(fraction, min_frequency, max_frequency) / freqIncreaseAmount) * freqIncreaseAmount)
		end
	end
	scale.Paint = function(this, w, h)
		surface.SetDrawColor(color_line)
		surface.DrawRect(margin, 41, scale_width + 2, 2)

		for i = 0, 8 do
			local x = margin + math.Round(scale_width * i / 8)

			surface.SetDrawColor(color_line)
			surface.DrawRect(x, 28, 2, 13)

			if i % 2 == 0 then
				DrawCentered(50 + i * 25, "SignalisRadioScale", x + 1, 9, color_text)
			end
		end

		if enabled then
			local fraction = (frequency - min_frequency) / (max_frequency - min_frequency)

			surface.SetDrawColor(color_white)
			surface.DrawRect(margin + math.Round(scale_width * fraction) - 1, 22, 5, 24)
		end
	end
end

function PANEL:AddSpectrum()
	local spectrum = self:Add("DPanel")
	spectrum:SetPos(150, 203)
	spectrum:SetSize(130, 66)
	spectrum:SetMouseInputEnabled(false)
	spectrum.Paint = function(this, w, h)
		local signal = enabled and GetClosestSignal()
		local strength = 0

		if signal then
			strength = GetSignalVolume(signal, math.abs(frequency - signal.frequency), LocalPlayer():GetPos():Distance(signal.pos))

			if IsValid(signal.sound) and nextFFT < CurTime() then
				local fft = AnalyzeFFT(signal.sound)

				if fft then
					recombinedFFTs = addAndCalculateLast5FFTs(fft)
				end

				nextFFT = CurTime() + 0.005
			end
		end

		for i = 1, 22 do
			local x = (i - 1) * 6

			surface.SetDrawColor(color_grid)
			surface.DrawRect(x + 1, 0, 2, h)

			if enabled then
				local level = signal and recombinedFFTs and math.Clamp(recombinedFFTs[i] * 2000 * strength / 120, 0, 1) or 0

				if level > 0.25 then
					receivedSignal = CurTime() + 0.25
				end

				local barHeight = math.max(math.Round(level * h), 2)

				surface.SetDrawColor(color_white)
				surface.DrawRect(x, h - barHeight, 4, barHeight)
			end
		end
	end
end

-- Only for this player and remembered between sessions. Clicking on the text mutes it, the mouse wheel works too
function PANEL:AddVolume()
	local width = panel_width - 24

	-- the steps begin after the longer one of the two texts
	surface.SetFont("SignalisRadioText")
	local bars_x = math.max((surface.GetTextSize("VOLUME")), (surface.GetTextSize("MUTED"))) + 6
	local bar_width = math.floor((width - bars_x) / volume_steps)
	bars_x = width - bar_width * volume_steps

	local function SetVolume(newVolume)
		newVolume = math.Clamp(newVolume, 0, volume_steps)

		if newVolume != volume then
			volume = newVolume
			cookie.Set("signalisRadioVolume", volume)
		end
	end

	local bar = self:Add("DButton")
	bar:SetText("")
	bar:SetPos(12, 317)
	bar:SetSize(width, 30)
	bar.Think = function(this)
		if this:IsDown() then
			SetVolume(math.ceil((this:ScreenToLocal(gui.MouseX(), 0) - bars_x) / bar_width))
		end
	end
	bar.OnMouseWheeled = function(this, delta)
		SetVolume(volume + (delta > 0 and 1 or -1))

		return true
	end
	bar.Paint = function(this, w, h)
		draw.SimpleText(volume > 0 and "VOLUME" or "MUTED", "SignalisRadioText", 0, h / 2, this:IsHovered() and color_white or color_text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		for i = 1, volume_steps do
			surface.SetDrawColor(i > volume and color_grid or enabled and radioColor or color_line)
			surface.DrawRect(bars_x + (i - 1) * bar_width + 3, 4, bar_width - 3, h - 8)
		end
	end
end

function PANEL:AddTranscription()
	local transcription_panel = self:Add("DPanel")
	transcription_panel:SetPos(12, 353)
	transcription_panel:SetSize(panel_width - 24, 122)
	transcription_panel:SetMouseInputEnabled(false)
	transcription_panel.Paint = function(this, w, h)
		DrawBorder(0, 0, w, h)

		if !enabled then return end

		local signal = GetClosestSignal()
		local quality = signal and GetTranscriptionQuality(signal) or 0
		local text = signal and GetSignalTranscription(signal) or ""
		local time = transcription_time

		-- There is no sound for a moment when the recording loops, that's not a lost signal
		if quality <= 0 or text == "" or (!time and !transcription_sound) then
			draw.SimpleText(transcription_empty_text, "SignalisRadioTranscriptionEmpty", w / 2, h / 2, transcription_empty_color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end

		UpdateTranscription(text, w - transcription_padding * 2 - transcription_cursor_width)

		-- Follows the recording itself, so the letters always match what is being heard
		time = time or -1
		local lines, lastTime = GetReceivedLines(time)
		local fontHeight = draw.GetFontHeight("SignalisRadioTranscription")
		local maxLines = math.max(math.floor((h - fontHeight) / transcription_line_height) + 1, 1)
		local firstLine = math.max(#lines - maxLines + 1, 1)
		local cursorX, cursorY = transcription_padding, 0

		-- Older lines scroll away once the screen is full
		for i = firstLine, #lines do
			cursorY = (i - firstLine) * transcription_line_height

			local lineWidth = draw.SimpleText(lines[i], "SignalisRadioTranscription", transcription_padding, cursorY, color_white)
			cursorX = transcription_padding + lineWidth
		end

		-- The cursor blinks while there is nothing to write
		if time - lastTime <= transcription_letter_time or CurTime() % 1 < 0.5 then
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawRect(cursorX, cursorY + 7, transcription_cursor_width, transcription_cursor_height)
		end
	end
end

vgui.Register("ixRadioPanel", PANEL, "DFrame")
