local PLUGIN = PLUGIN

-- The insane pick up number stations. A few voices read random numbers over each other through static, like someone slowly
-- turning a dial between them. Only this client hears it. The voices come from schema/sh_number_station.lua.

local LEVEL = 2 -- the hallucination level it starts at, see cl_hallucinations.lua. Being insane is 2
local FIRST_DELAY = {30, 90} -- seconds
local DELAY = {100, 240} -- between two, halved at the worst level
local LENGTH = {28, 50}

local FADE_IN, FADE_OUT = 6, 7
local FADE_STOP = 1.5 -- when it has to end early
local CUT_PRESSURE = 0.65 -- from here on it doesn't fade out. Everything gets louder at once, then it's suddenly silent
local SWELL = 7

local MIN_VOICES, MAX_VOICES = 2, 4
local VOICE_DELAY = 3.5 -- seconds between each voice joining in
local VOICE_VOLUME = 0.5
local STATIC_VOLUME = 0.9

local STATIC = "eternalis/signalis_radio/tcp_random_radio_static.mp3"

local current -- what is playing right now
local nextStart

local function smooth(fraction)
	fraction = math.Clamp(fraction, 0, 1)

	return fraction * fraction * (3 - 2 * fraction)
end

-- 0 to 1, slowly going back and forth without ever sounding like a loop
local function drift(time, seed, speed)
	return 0.5 + 0.3 * math.sin(time * speed + seed) + 0.2 * math.sin(time * speed * 0.43 + seed * 2.7)
end

-- enough for a voice to never run out before the end
local function randomNumbers(length)
	local groups = {}

	for i = 1, math.ceil(length / 3.5) + 1 do
		groups[i] = string.format("%05d", math.random(0, 99999))
	end

	return table.concat(groups, " ")
end

local function removeChannel(source)
	if IsValid(source.channel) then
		source.channel:Stop()
	end

	source.channel = nil

	-- every voice is a new sound file, they would pile up
	if source.station then
		ix.numberStation.Remove(source.station)
		source.station = nil
	end
end

local function stopTransmission()
	if !current then return end

	local old = current
	current = nil

	for _, source in ipairs(old.sources) do
		removeChannel(source)
	end
end

local function loadSource(transmission, source, path)
	source.bLoaded = true

	sound.PlayFile(path, "noplay", function(channel)
		if !IsValid(channel) then return end

		-- it can already be over by the time it's loaded
		if current != transmission then
			channel:Stop()
			return
		end

		channel:SetVolume(0)
		channel:Play()
		source.channel = channel
	end)
end

local function startVoice(transmission, source)
	source.station = ix.numberStation.GetSound(randomNumbers(transmission.length), 0, 1, source.voice.id)

	local path = ix.numberStation.GetFile(source.station)

	-- it stays the same when the clips aren't installed
	if path != source.station then
		loadSource(transmission, source, path)
	else
		source.bLoaded = true
	end
end

local function addStatic(transmission)
	if #PLUGIN.GetInstalledSounds({STATIC}) == 0 then return end

	local source = {kind = "static"}

	table.insert(transmission.sources, source)
	loadSource(transmission, source, "sound/" .. STATIC)
end

function PLUGIN:IsTransmitting()
	return current != nil
end

-- 0 to 1, follows how loud it is. For cl_camera.lua
function PLUGIN:GetTransmissionStrength()
	return current and current.volume or 0
end

function PLUGIN:StartTransmission(pressure)
	stopTransmission()

	local transmission = {
		start = CurTime(),
		length = math.Rand(LENGTH[1], LENGTH[2]),
		pressure = pressure,
		bCut = pressure >= CUT_PRESSURE,
		sources = {}
	}

	current = transmission

	addStatic(transmission)

	-- never the same voice twice
	local voices = table.Copy(ix.numberStation.voices)
	local count = math.Round(Lerp(pressure, MIN_VOICES, MAX_VOICES))
	local side = math.random(2) == 1 and 1 or -1

	for i = 1, math.min(count, #voices) do
		table.insert(transmission.sources, {
			kind = "voice",
			voice = table.remove(voices, math.random(#voices)),
			from = (i - 1) * VOICE_DELAY,
			seed = i * math.pi * 2 / count, -- spread out, so they take turns at being the clear one
			side = i % 2 == 0 and side or -side,
			rate = math.Rand(0.88, 1)
		})
	end
end

local function updateTransmission(transmission)
	local time = CurTime() - transmission.start
	local left = transmission.length - time

	if transmission.stopAt then
		left = transmission.stopAt - CurTime()
	end

	if left <= 0 then
		stopTransmission()
		return
	end

	local fade = transmission.stopAt and FADE_STOP or transmission.bCut and 0.05 or FADE_OUT
	local volume = smooth(time / FADE_IN) * smooth(left / fade) * Lerp(transmission.pressure, 0.55, 1)
	transmission.volume = volume

	local swell = transmission.bCut and !transmission.stopAt and smooth(1 - left / SWELL) or 0

	local clearest, total = 0, 0

	for _, source in ipairs(transmission.sources) do
		if source.kind == "voice" then
			if !source.bLoaded and time >= source.from then
				startVoice(transmission, source)
			end

			-- how well it's tuned in. It's never gone completely, so there is always someone in the background
			local clarity = Lerp(smooth(drift(time, source.seed, 0.55) * 1.3 - 0.15), 0.1, 1)

			source.clarity = math.max(clarity, swell * 0.85) * smooth((time - source.from) / 3)
			clearest = math.max(clearest, source.clarity)
			total = total + source.clarity
		end
	end

	-- several clear ones at once would only be loud
	local balance = 1 / math.max(total, 1) ^ 0.5

	for _, source in ipairs(transmission.sources) do
		local channel = source.channel

		if IsValid(channel) then
			if source.kind == "voice" then
				channel:SetVolume(volume * VOICE_VOLUME * source.clarity * balance)
				channel:SetPan(source.side * Lerp(drift(time, source.seed + 3, 0.3), 0.15, 0.9))
				-- wavers a bit, like a badly tuned radio
				channel:SetPlaybackRate(source.rate + math.sin(time * 1.7 + source.seed) * 0.012 - swell * 0.12)
			else
				-- the recording can be shorter than the transmission
				if channel:GetState() == GMOD_CHANNEL_STOPPED then
					channel:SetTime(0)
					channel:Play()
				end

				-- comes up while nobody is tuned in
				channel:SetVolume(volume * STATIC_VOLUME * (Lerp(clearest, 1, 0.35) + swell * 0.5))
			end
		end
	end
end

local function canTransmit()
	return ix.config.Get("sanityHallucinations", true) and ix.config.Get("sanityTransmissions", true)
end

hook.Add("Think", "ixSanityTransmission", function()
	local client = LocalPlayer()
	if !IsValid(client) or !client.GetCharacter then return end

	local level = PLUGIN:GetHallucinationLevel()
	-- nothing plays over the thumping right before they faint, and while they are out
	local bQuiet = !client:Alive() or !client:GetCharacter() or PLUGIN:IsFainted() or PLUGIN:HasArrived()

	if current then
		if !current.stopAt and (bQuiet or !current.bForced and (level < LEVEL or !canTransmit())) then
			current.stopAt = CurTime() + FADE_STOP
		end

		updateTransmission(current)
		return
	end

	if bQuiet or level < LEVEL or !canTransmit() then
		nextStart = nil
	elseif !nextStart then
		nextStart = CurTime() + math.Rand(FIRST_DELAY[1], FIRST_DELAY[2])
	elseif nextStart < CurTime() then
		nextStart = CurTime() + LENGTH[2] + math.Rand(DELAY[1], DELAY[2]) * (level == 3 and 0.5 or 1)
		PLUGIN:StartTransmission((PLUGIN:GetPressure()))
	end
end)

-- from /CharTransmission, works on anyone
net.Receive("ixSanityTransmission", function()
	PLUGIN:StartTransmission(net.ReadFloat())
	current.bForced = true
end)
