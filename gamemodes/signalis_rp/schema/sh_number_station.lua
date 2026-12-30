-- A number station that reads out any numbers, put together from pieces of real recordings.
-- They are from the Conet Project, except for G06, E11a and S11a, which are from cryptomuseum.com (by Karsten Hansky).
-- Its settings are kept in the sound path of a radio signal: "numberstation:<voice>:<melody>:<repeats>:<numbers>"
-- Clients turn that into an actual sound file, so the radio can treat it like every other recording.

ix.numberStation = ix.numberStation or {}

local PREFIX = "numberstation:"
local CLIP_FOLDER = "sound/eternalis/signalis_radio/numbers/"

-- Every voice has a folder with these. 0 to 9 are the digits, "pause" is its background noise with nobody talking.
local CLIPS = {"0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "pause"}

-- The melody is shared by all voices
local MELODY = "oddity/melody"

-- The first one is the default. The id is the name of the folder and part of the saved sound path.
-- callout is a clip that is said twice before the numbers, not every voice has one.
-- digitPause is how many seconds there are between digits, on top of the silence that is already in the clips.
ix.numberStation.voices = {
	{id = "oddity", name = "Three note oddity (German machine)", digitPause = 0, callout = "achtung"},
	{id = "lady", name = "German lady", digitPause = 0.35},
	{id = "man", name = "German man", digitPause = 0.35},
	{id = "sample", name = "Sample count (German)", digitPause = 0.2},
	{id = "russian", name = "Russian count", digitPause = 0.3}, -- only counts from 1 to 10, so 0 is read as "ten"
	{id = "smolensk", name = "G06 German lady", digitPause = 0.25},
	{id = "english", name = "E11a English", digitPause = 0.15, callout = "attention"},
	{id = "slavic", name = "S11a Russian", digitPause = 0.15}
}

ix.numberStation.limits = {
	melody = {min = 0, max = 10}, -- how many times the melody plays before the numbers
	repeats = {min = 1, max = 3} -- how many times every group is read
}

-- Networked strings can't be longer than 511 bytes, and every digit takes two thirds of a second to read
ix.numberStation.maxNumbers = 250

-- Falls back to the default voice
function ix.numberStation.GetVoice(id)
	for _, voice in ipairs(ix.numberStation.voices) do
		if (voice.id == id) then
			return voice
		end
	end

	return ix.numberStation.voices[1]
end

-- Leaves only groups of digits with a single space between them
function ix.numberStation.Normalize(numbers)
	local groups = {}

	for group in numbers:sub(1, ix.numberStation.maxNumbers):gmatch("%d+") do
		groups[#groups + 1] = group
	end

	return table.concat(groups, " ")
end

function ix.numberStation.GetSound(numbers, melody, repeats, voice)
	local limits = ix.numberStation.limits

	melody = math.Clamp(math.floor(melody), limits.melody.min, limits.melody.max)
	repeats = math.Clamp(math.floor(repeats), limits.repeats.min, limits.repeats.max)

	return PREFIX .. ix.numberStation.GetVoice(voice).id .. ":" .. melody .. ":" .. repeats .. ":" .. ix.numberStation.Normalize(numbers)
end

-- The opposite of GetSound, returns nothing if the sound isn't a number station
function ix.numberStation.Parse(path)
	-- Ones that were saved before there were other voices don't have the voice in them
	local voice, melody, repeats, numbers = path:match("^" .. PREFIX .. "(%a*):?(%d+):(%d+):([%d ]+)$")

	if (!numbers) then
		return
	end

	local limits = ix.numberStation.limits

	return {
		voice = ix.numberStation.GetVoice(voice),
		numbers = ix.numberStation.Normalize(numbers),
		melody = math.Clamp(tonumber(melody), limits.melody.min, limits.melody.max),
		repeats = math.Clamp(tonumber(repeats), limits.repeats.min, limits.repeats.max)
	}
end

if (SERVER) then
	for _, voice in ipairs(ix.numberStation.voices) do
		for _, name in ipairs(CLIPS) do
			resource.AddSingleFile(CLIP_FOLDER .. voice.id .. "/" .. name .. ".wav")
		end

		if (voice.callout) then
			resource.AddSingleFile(CLIP_FOLDER .. voice.id .. "/" .. voice.callout .. ".wav")
		end
	end

	resource.AddSingleFile(CLIP_FOLDER .. MELODY .. ".wav")

	return
end

local CACHE_FOLDER = "signalis_number_stations"

-- The clips are all 16 bit mono with a plain 44 byte header
local SAMPLE_RATE = 11025
local SAMPLE_BYTES = 2
local HEADER_BYTES = 44

local CALLOUT_PAUSE = 1
local GROUP_PAUSE = 0.6
local END_PAUSE = 4

local loadedClips = {}
local stations = {}

local function LoadClip(name)
	if (!loadedClips[name]) then
		local data = file.Read(CLIP_FOLDER .. name .. ".wav", "GAME")

		if (!data or #data <= HEADER_BYTES) then
			ErrorNoHalt("Number station sound is missing: " .. CLIP_FOLDER .. name .. ".wav\n")
			return
		end

		loadedClips[name] = data:sub(HEADER_BYTES + 1)
	end

	return loadedClips[name]
end

-- Everything that is needed for a voice, or nothing if some of it is missing
local function LoadClips(voice)
	local clips = {melody = LoadClip(MELODY)}

	if (!clips.melody) then
		return
	end

	for _, name in ipairs(CLIPS) do
		clips[name] = LoadClip(voice.id .. "/" .. name)

		if (!clips[name]) then
			return
		end
	end

	if (voice.callout) then
		clips.callout = LoadClip(voice.id .. "/" .. voice.callout)

		if (!clips.callout) then
			return
		end
	end

	return clips
end

-- A little endian number, the way wav files store them
local function PackNumber(number, bytes)
	local packed = {}

	for i = 1, bytes do
		packed[i] = string.char(number % 256)
		number = math.floor(number / 256)
	end

	return table.concat(packed)
end

local function GetHeader(size)
	return "RIFF" .. PackNumber(HEADER_BYTES - 8 + size, 4) .. "WAVE" ..
		"fmt " .. PackNumber(16, 4) .. PackNumber(1, 2) .. PackNumber(1, 2) ..
		PackNumber(SAMPLE_RATE, 4) .. PackNumber(SAMPLE_RATE * SAMPLE_BYTES, 4) ..
		PackNumber(SAMPLE_BYTES, 2) .. PackNumber(SAMPLE_BYTES * 8, 2) ..
		"data" .. PackNumber(size, 4)
end

-- Returns the sound data and a transcription timed to it, in the format of ParseTranscription in cl_radio.lua
local function Compose(settings, clips)
	local audio, size = {}, 0
	local text = {}

	local function Add(data)
		audio[#audio + 1] = data
		size = size + #data
	end

	local function AddPause(seconds)
		local left = math.floor(seconds * SAMPLE_RATE) * SAMPLE_BYTES

		while (left > 0) do
			local data = clips.pause:sub(1, left)

			Add(data)
			left = left - #data
		end
	end

	local function GetTime()
		return size / SAMPLE_BYTES / SAMPLE_RATE
	end

	for _ = 1, settings.melody do
		Add(clips.melody)
	end

	AddPause(CALLOUT_PAUSE)

	for i = 1, clips.callout and 2 or 0 do
		local from = GetTime()

		Add(clips.callout)
		text[#text + 1] = string.format("{%.2f-%.2f}%s", from + 0.1, GetTime() - 0.2, settings.voice.callout:upper())
		text[#text + 1] = i == 1 and " " or "\n"
		AddPause(CALLOUT_PAUSE)
	end

	for group in settings.numbers:gmatch("%d+") do
		for i = 1, settings.repeats do
			for digit in group:gmatch("%d") do
				-- The clips start with a moment of silence
				text[#text + 1] = string.format("{%.2f}%s", GetTime() + 0.15, digit)
				Add(clips[digit])
				AddPause(settings.voice.digitPause)
			end

			text[#text + 1] = i < settings.repeats and " " or "\n"
			AddPause(GROUP_PAUSE)
		end
	end

	AddPause(END_PAUSE)

	return GetHeader(size) .. table.concat(audio), (table.concat(text):gsub("%s+$", ""))
end

-- The file and transcription of a number station, or nothing if the sound isn't one.
-- The radio asks for these all the time, so every station is only made once.
local function GetStation(path)
	if (stations[path] != nil) then
		return stations[path] or nil
	end

	stations[path] = false

	local settings = ix.numberStation.Parse(path)

	if (!settings) then
		return
	end

	local clips = LoadClips(settings.voice)

	if (!clips) then
		return
	end

	local data, transcription = Compose(settings, clips)
	local name = CACHE_FOLDER .. "/" .. util.CRC(path) .. ".wav"

	file.CreateDir(CACHE_FOLDER)
	file.Write(name, data)

	stations[path] = {file = "data/" .. name, transcription = transcription}

	return stations[path]
end

-- Returns a path that sound.PlayFile can play, which is the same one for normal recordings
function ix.numberStation.GetFile(path)
	local station = GetStation(path)

	return station and station.file or path
end

function ix.numberStation.GetTranscription(path)
	local station = GetStation(path)

	return station and station.transcription
end

-- For ones that are only needed once
function ix.numberStation.Remove(path)
	local station = stations[path]

	if (station) then
		file.Delete((station.file:gsub("^data/", "")))
	end

	stations[path] = nil
end

-- They can take up a few megabytes each, so the ones from previous sessions aren't kept
for _, name in ipairs(file.Find(CACHE_FOLDER .. "/*.wav", "DATA")) do
	file.Delete(CACHE_FOLDER .. "/" .. name)
end
