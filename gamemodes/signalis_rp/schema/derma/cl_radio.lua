
local PANEL = {}

local radio_mockup = "eternalis/radio/radio_mockup.png"

local radio_icon_tuner = "eternalis/radio/radio_icon_tuner.png"
local radio_icon_welle = "eternalis/radio/radio_icon_welle.png"
local radio_icon_att = "eternalis/radio/radio_icon_att.png"
local radio_icon_burst = "eternalis/radio/radio_icon_burst.png"
local radio_icon_test = "eternalis/radio/radio_icon_test.png"
local radio_icon_signal = "eternalis/radio/radio_icon_signal.png"
local radio_icon_data = "eternalis/radio/radio_icon_data.png"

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

local size = 2
local bH = 48
local radioColor = Color(204, 53, 0, 255)

local enabled = false
local frequency = 160000
local freqIncreaseAmount = 100
local freqIncreaseAmountFast = 500
local nextToggle = 0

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
						loopedStaticSound:SetVolume(math.Clamp(intensity, 0.1, 1), 0)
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
                            v.sound:SetVolume(GetSignalVolume(v, freqDist, posDist), 0)
                        end
					end
				end
			end
		end
	end
end

local last5FFTs = {}
local lastFFT = nil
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

local is_icon_tuner_enabled = true
local is_icon_welle_enabled = true
local receivedSignal = 0

-- The inside of the TRANSKRIPTION box, in pixels of radio_mockup.png (146x255)
local mockup_width, mockup_height = 146, 255
local transcription_box = {x = 4, y = 187, w = 138, h = 61}
local transcription_padding = 18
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

local function SetRunning(bEnabled)
	enabled = bEnabled
	surface.PlaySound(sound_switch)

	if !enabled then
		KillAllSounds()
		hook.Remove("Tick", "SignalisRadioTick")
		hook.Remove("HUDPaint", "SignalisRadioDrawOutside")
	else
		hook.Add("Tick", "SignalisRadioTick", WhileRadioRunning)
		hook.Add("HUDPaint", "SignalisRadioDrawOutside", DrawOutsideRadio)
	end

	if IsValid(frequencyTextEntry) then
		frequencyTextEntry:SetDisabled(!enabled)

		if enabled then
			frequencyTextEntry:SetValue(tostring(frequency))
		else
			frequencyTextEntry:SetText("")
		end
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
	return GetEquippedModule() != nil, enabled, frequency
end

-- Turns it on if it's off
function ix.radioModule.Tune(newFrequency)
	local item = GetEquippedModule()

	if !item then return end

	frequency = math.Clamp(math.Round(newFrequency), 50000, 250000)

	if !enabled then
		SetRunning(true)

		net.Start("ixRadioEnabled")
			net.WriteUInt(item.invID, 18)
			net.WriteUInt(frequency, 18)
			net.WriteBool(true)
		net.SendToServer()

		return
	end

	if IsValid(frequencyTextEntry) then
		frequencyTextEntry:SetValue(tostring(frequency))
	end

	sendFrequency(item.invID, frequency)
end

function PANEL:Init()
	self:SetSize(146 * size, 255 * size + bH)
	self:SetPos(4, 4)
	self:SetTitle("Radio module")
	self:ParentToHUD()
	self:SetDeleteOnClose(true)
	self:SetMouseInputEnabled(true)

	local panel = self:Add("DPanel")
	panel:Dock(FILL)

	local btnPanel = self:Add("DPanel")
	btnPanel:Dock(BOTTOM)
	btnPanel:SetHeight(bH)

	local buttonDecreaseFast = btnPanel:Add("DButton")
	buttonDecreaseFast:SetText("")
	buttonDecreaseFast:SetHeight(bH)
	buttonDecreaseFast:SetWidth(28)
	buttonDecreaseFast:Dock(LEFT)
	buttonDecreaseFast.Paint = function(this, w, h)
        --draw.RoundedBox(4, 0, 0, w, h, Color(25, 75, 25, 100))
		if enabled then
			draw.TextShadow({
				text = "<<",
				font = "SignalisRadioButtonsFast",
				pos = {w / 2, h / 2},
				xalign = TEXT_ALIGN_CENTER,
				yalign = TEXT_ALIGN_CENTER,
				color = color_white
			}, 1, 255)
		end
	end
	buttonDecreaseFast.Think = function()
		if enabled and buttonDecreaseFast:IsDown() then
			frequency = math.Clamp(frequency - freqIncreaseAmountFast, 50000, 250000)
			frequencyChanged(self, frequency)
			frequencyTextEntry:SetValue(tostring(frequency))
		end
	end

	local buttonDecrease = btnPanel:Add("DButton")
	buttonDecrease:SetText("")
	buttonDecrease:SetHeight(bH)
	buttonDecrease:SetWidth(28)
	buttonDecrease:Dock(LEFT)
	buttonDecrease.Paint = function(this, w, h)
        --draw.RoundedBox(4, 0, 0, w, h, Color(75, 25, 25, 100))
		if enabled then
			draw.TextShadow({
				text = "<",
				font = "SignalisRadioButtons",
				pos = {w / 2, h / 2},
				xalign = TEXT_ALIGN_CENTER,
				yalign = TEXT_ALIGN_CENTER,
				color = color_white
			}, 1, 255)
		end
	end
	buttonDecrease.Think = function()
		if enabled and buttonDecrease:IsDown() then
			frequency = math.Clamp(frequency - freqIncreaseAmount, 50000, 250000)
			frequencyChanged(self, frequency)
			frequencyTextEntry:SetValue(tostring(frequency))
		end
	end

	local btn = btnPanel:Add("DButton")
	btn:SetMouseInputEnabled(true)
	btn:SetText("")
	btn:SetSize(146 * size - 12, bH)
	btn:Dock(FILL)
	btn.DoClick = function()
		if nextToggle < CurTime() then
			SetRunning(!enabled)
			nextToggle = CurTime() + 0.2

			setEnabledAndFrequency(self, enabled, frequency)
		end
	end
	btn.Paint = function(this, w, h)
		surface.SetDrawColor(radioColor.r, radioColor.g, radioColor.b, 255)
		surface.DrawRect(4, 4, w - 8, h - 8)

		surface.SetDrawColor(25, 25, 25, 255)
		surface.DrawRect(6, 6, w - 12, h - 12)

		local text = "Turn on"
		if enabled then
			text = "Turn off"
		end
		draw.TextShadow({
			text = text,
			font = "SignalisRadioFontToggle",
			pos = {w / 2, h / 2},
			xalign = TEXT_ALIGN_CENTER,
			yalign = TEXT_ALIGN_CENTER,
			color = color_white
		}, 1, 255)
	end

	local buttonIncreaseFast = btnPanel:Add("DButton")
	buttonIncreaseFast:SetText("")
	buttonIncreaseFast:SetHeight(bH)
	buttonIncreaseFast:SetWidth(28)
	buttonIncreaseFast:Dock(RIGHT)
	buttonIncreaseFast.Paint = function(this, w, h)
		if enabled then
			draw.TextShadow({
				text = ">>",
				font = "SignalisRadioButtonsFast",
				pos = {w / 2, h / 2},
				xalign = TEXT_ALIGN_CENTER,
				yalign = TEXT_ALIGN_CENTER,
				color = color_white
			}, 1, 255)
		end
	end
	buttonIncreaseFast.Think = function()
		if enabled and buttonIncreaseFast:IsDown() then
			frequency = math.Clamp(frequency + freqIncreaseAmountFast, 50000, 250000)
			frequencyTextEntry:SetValue(tostring(frequency))
			frequencyChanged(self, frequency)
		end
	end

	local buttonIncrease = btnPanel:Add("DButton")
	buttonIncrease:SetText("")
	buttonIncrease:SetHeight(bH)
	buttonIncrease:SetWidth(28)
	buttonIncrease:Dock(RIGHT)
	buttonIncrease.Paint = function(this, w, h)
		if enabled then
			draw.TextShadow({
				text = ">",
				font = "SignalisRadioButtons",
				pos = {w / 2, h / 2},
				xalign = TEXT_ALIGN_CENTER,
				yalign = TEXT_ALIGN_CENTER,
				color = color_white
			}, 1, 255)
		end
	end
	buttonIncrease.Think = function()
		if enabled and buttonIncrease:IsDown() then
			frequency = math.Clamp(frequency + freqIncreaseAmount, 50000, 250000)
			frequencyTextEntry:SetValue(tostring(frequency))
			frequencyChanged(self, frequency)
		end
	end

	local img_bg = vgui.Create("DImage", panel)
	img_bg:Dock(FILL)
	img_bg:SetImage(radio_mockup)

	local bar_range_start = 47 * size
	local bar_range_width = 103 * size

	local bar_width = 2 * size
	local bar_height = 8 * size

	local signal_bars_start = 45 * size
	local signalis_bars = {
		-- 7 x 4
		[1] = 4,
		[2] = 4,
		[3] = 4,
		[4] = 4,
		[5] = 4,
		[6] = 4,
		[7] = 4,

		[8] = 3,

		-- 8 x 4
		[9] = 4,
		[10] = 4,
		[11] = 4,
		[12] = 4,
		[13] = 4,
		[14] = 4,
		[15] = 4,
		[16] = 4,

		[17] = 3,

		-- 8 x 4
		[18] = 4,
		[19] = 4,
		[20] = 4,
		[21] = 4,
		[22] = 4,
		[23] = 4,
		[24] = 4,
		[25] = 4,

		[26] = 3,

		-- 8 x 4
		[27] = 4,
		[28] = 4,
		[29] = 4,
		[30] = 4,
		[31] = 4,
		[32] = 4,
		[33] = 4,
		[34] = 4,

		[35] = 3,

		-- 9 x 4
		[36] = 4,
		[37] = 4,
		[38] = 4,
		[39] = 4,
		[40] = 4,
		[41] = 4,
		[42] = 4,
		[44] = 4,
		[45] = 4,
	}

	local signal_bar_height = 2

	if is_icon_tuner_enabled then
		local img_icon_tuner = vgui.Create("DImage", img_bg)
		img_icon_tuner:SetImage(radio_icon_tuner)
		img_icon_tuner:Dock(FILL)
		local originalPaint = img_icon_tuner.Paint
		img_icon_tuner.Paint = function(this, w, h)
			if enabled then
				originalPaint(this, w, h)
			end
		end
	end

	if is_icon_welle_enabled then
		local img_icon_welle = vgui.Create("DImage", img_bg)
		img_icon_welle:SetImage(radio_icon_welle)
		img_icon_welle:Dock(FILL)
		local originalPaint = img_icon_welle.Paint
		img_icon_welle.Paint = function(this, w, h)
			if enabled then
				originalPaint(this, w, h)
			end
		end
	end

	local img_icon_data = vgui.Create("DImage", img_bg)
	img_icon_data:SetImage(radio_icon_data)
	img_icon_data:Dock(FILL)
	local originalDataPaint = img_icon_data.Paint
	img_icon_data.Paint = function(this, w, h)
		if enabled then
			local signal = GetClosestSignal()
			if signal and signal.lastDistance and signal.lastDistance < 30000 then
				originalDataPaint(this, w, h)
			end
		end
	end

	local img_icon_signal = vgui.Create("DImage", img_bg)
	img_icon_signal:SetImage(radio_icon_signal)
	img_icon_signal:Dock(FILL)
	local originalSignalPaint = img_icon_signal.Paint
	img_icon_signal.Paint = function(this, w, h)
		if enabled then
			local signal = GetClosestSignal()
			if signal and signal.lastDistance and signal.lastDistance < 30000 and receivedSignal > CurTime() then
				originalSignalPaint(this, w, h)
			end
		end
	end

	local img_icon_burst = vgui.Create("DImage", img_bg)
	img_icon_burst:SetImage(radio_icon_burst)
	img_icon_burst:Dock(FILL)
	local originalBurstPaint = img_icon_burst.Paint
	img_icon_burst.Paint = function(this, w, h)
		if enabled then
			local signal = GetClosestSignal()
			if signal and signal.lastDistance and signal.lastDistance < 30000 and signal.is_burst then
				originalBurstPaint(this, w, h)
			end
		end
	end

	local img_overlay = vgui.Create("DPanel", img_bg)
	img_overlay:Dock(FILL)
	img_overlay.Paint = function(this, w, h)
		draw.Text({
			text = "RECEIVER",
			font = "SignalisRadioReceiver",
			pos = {w / 2, 9 * size},
			xalign = TEXT_ALIGN_CENTER,
			yalign = TEXT_ALIGN_CENTER,
			color = color_black
		}, 1, 255)

		if enabled then
			-- draw frequency
			/*
			local frq = tostring(frequency)
			if string.len(frq) < 6 then
				frq = "0" .. frq
			end
			draw.Text({
				text = string.Left(frq, 3) .. "." .. string.Right(frq, 3),
				font = "SignalisRadioFrequency",
				pos = {w / 2 + 2, 39 * size},
				xalign = TEXT_ALIGN_CENTER,
				yalign = TEXT_ALIGN_CENTER,
				color = radioColor
			}, 1, 255)
			*/

			-- frequency bar
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawRect(bar_range_start + (bar_range_width * ((frequency - 50000) / 250000)), 68 * size, bar_width, bar_height)

			-- signal bars
			local signal = GetClosestSignal()
			local pos = signal_bars_start
			local isOdd = true
			local num = 1

			if signal and signal.sound and (lastFFT == nil or nextFFT < CurTime()) then
				lastFFT = AnalyzeFFT(signal.sound)

				recombinedFFTs = addAndCalculateLast5FFTs(lastFFT)

				nextFFT = CurTime() + 0.005
			end

			local signalStrength = 0

			if signal then
				signalStrength = GetSignalVolume(signal, math.abs(frequency - signal.frequency), LocalPlayer():GetPos():Distance(signal.pos))
			end

			for k,v in pairs(signalis_bars) do
				isOdd = !isOdd

				if isOdd then
					local barLength = signal_bar_height

					if signal != nil then
						if recombinedFFTs and recombinedFFTs[num] then
							barLength = math.Clamp(((recombinedFFTs[num] * 1000) * signalStrength) * 2, signal_bar_height, 120)

							if barLength > 30 then
								receivedSignal = CurTime() + 0.07
							end
						end
						num = num + 1
					end

					surface.SetDrawColor(255, 255, 255, 255)
					surface.DrawRect(pos, (140 * size) - barLength, v, barLength)
				end
 
				pos = pos + v
			end
		end
	end

	local transcription_panel = vgui.Create("DPanel", img_bg)
	transcription_panel.Paint = function(this, w, h)
		if !enabled then
			ResetTranscription()
			return
		end

		local signal = GetClosestSignal()
		local quality = signal and GetTranscriptionQuality(signal) or 0
		local text = signal and GetSignalTranscription(signal) or ""

		local time = nil

		if quality > 0 then
			time = UpdateReception(signal)
		else
			ResetTranscription()
		end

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

	-- The mockup is scaled to fit the window, so the text area has to be scaled the same way
	img_bg.PerformLayout = function(this, w, h)
		local scaleX, scaleY = w / mockup_width, h / mockup_height

		transcription_panel:SetPos(math.Round(transcription_box.x * scaleX), math.Round(transcription_box.y * scaleY))
		transcription_panel:SetSize(math.floor(transcription_box.w * scaleX), math.floor(transcription_box.h * scaleY))
	end

	frequencyTextEntry = vgui.Create("DTextEntry", self)
	frequencyTextEntry:SetPos(28 * size + 1 + 4, 34 * size + 1)
	frequencyTextEntry:SetSize(92 * size - 2 - 4, 36 * size)
	frequencyTextEntry:SetNumeric(true)
	frequencyTextEntry:SetEditable(true)
	frequencyTextEntry:SetDisabled(false)
	frequencyTextEntry:SetMultiline(false)

	local originalCaretPos = nil
	frequencyTextEntry.Think = function()
		if enabled and originalCaretPos == nil and frequencyTextEntry:GetCaretPos() != 0 then
			if originalCaretPos != frequencyTextEntry:GetCaretPos() then
				originalCaretPos = frequencyTextEntry:GetCaretPos()
				frequencyTextEntry.Think = nil
			end
		end
	end

	frequencyTextEntry.OnValueChange = function(this, value)
		if value then
			if tonumber(value) > 250000 then
				local caretPos = this:GetCaretPos()
				this:SetText("250000")
				this:SetCaretPos(caretPos - 1)
				frequency = 250000

			elseif tonumber(value) < 50000 then
				local caretPos = this:GetCaretPos()
				this:SetText("50000")
				this:SetCaretPos(caretPos + 1)
				frequency = 50000
			else

				frequency = tonumber(value)
			end

			-- typed ones have to reach the server too
			frequencyChanged(self, frequency)
		end
	end
	frequencyTextEntry:SetFont("SignalisRadioFrequency")
	frequencyTextEntry:SetPaintBackground(false)
	frequencyTextEntry:SetTextColor(color_white)

	frequencyTextEntry.Paint = function(this, w, h)
		if enabled then
			local txt = this:GetText()
			local caretPos = this:GetCaretPos()

			surface.SetFont("SignalisRadioFrequency")
			local cW, cH = surface.GetTextSize("9")
			local sW, sH = surface.GetTextSize(txt)
			local tW, tH = surface.GetTextSize(string.sub(txt, 1, caretPos))

			-- draw caret pos line after the text
			draw.Text({
				text = txt,
				font = "SignalisRadioFrequency",
				pos = {w / 2, h / 2 + 2},
				xalign = TEXT_ALIGN_CENTER,
				yalign = TEXT_ALIGN_CENTER,
				color = radioColor
			}, 1, 255)

			if originalCaretPos then
				-- draw caret
				draw.Text({
					text = "|",
					font = "SignalisRadioFrequency",
					pos = {((w - sW) / 2) + tW - (cW / 2), h / 2 + 2},
					xalign = TEXT_ALIGN_LEFT,
					yalign = TEXT_ALIGN_CENTER,
					color = color_white
				}, 1, 255)
			end
		end
	end

	if enabled then
		frequencyTextEntry:SetValue(tostring(frequency))
	end
end

vgui.Register("ixRadioPanel", PANEL, "DFrame")
