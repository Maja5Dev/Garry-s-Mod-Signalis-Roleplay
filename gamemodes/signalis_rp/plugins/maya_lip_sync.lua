local PLUGIN = PLUGIN

PLUGIN.name = "Lip Sync"
PLUGIN.author = "Maya"
PLUGIN.description = "Moves the mouths of characters while they talk in the chat or with their voice."
PLUGIN.license = [[meow]]

ix.lang.AddTable("english", {
	optLipSyncEnabled = "Moving mouths",
	optdLipSyncEnabled = "Moves the mouths of characters while they talk in the chat or with their voice."
})

ix.config.Add("lipSyncTextSpeed", 15, "How many characters of a chat message are spoken per second. Lower values keep the mouth moving for longer.", nil, {
	data = {min = 5, max = 40},
	category = "Lip Sync"
})

ix.config.Add("lipSyncMaxTime", 10, "The longest a mouth moves for one chat message, in seconds.", nil, {
	data = {min = 1, max = 30},
	category = "Lip Sync"
})

ix.config.Add("lipSyncVoiceSensitivity", 1, "How far mouths open with voice chat. Raise it if they barely move.", nil, {
	data = {min = 0.2, max = 5, decimals = 1},
	category = "Lip Sync"
})

if (SERVER) then
	util.AddNetworkString("ixLipSync")

	-- What is said out loud and how wide the mouth opens, from 1 to 3. Thoughts, telepathy and actions are left out.
	local CHAT_TYPES = {
		ic = 2,
		w = 1,
		y = 3,
		scream = 3,
		radio = 2,
		radio_whisper = 1,
		radio_yell = 3,
		module_radio = 2,
		request = 2,
		broadcast = 2,
		dispatch = 2
	}

	-- Everyone who can see the speaker gets this, also those too far away to hear them. That's why only the time is sent and
	-- not the text. Must not return anything, that would replace the message.
	function PLUGIN:PlayerMessageSend(speaker, chatType, text, bAnonymous, receivers, rawText, language)
		local level = CHAT_TYPES[chatType]

		-- without receivers the message is only being parsed, and an anonymous speaker shouldn't be given away
		if (!level or !receivers or bAnonymous or !IsValid(speaker)) then return end

		-- signed with the hands, see the languages plugin
		if (language and language.bSign) then return end

		local _, talkSpeed = speaker:GetTalkPitchAndSpeed()
		local time = text:utf8len() / ix.config.Get("lipSyncTextSpeed", 15) * (2 - talkSpeed)

		net.Start("ixLipSync")
			net.WriteEntity(speaker)
			net.WriteFloat(math.Clamp(time, 0.4, ix.config.Get("lipSyncMaxTime", 10)))
			net.WriteUInt(level, 2)
		net.SendPVS(speaker:EyePos())
	end

	return
end

ix.option.Add("lipSyncEnabled", ix.type.bool, true, {
	category = "Visual Effects"
})

-- The Maya playermodels have no face flexes or jaw, their mouths are the choices of a bodygroup. The female and the male mouths
-- are the same drawings in a different order, the male ones all use the adlermouth material.
-- Choices of the Mouth bodygroup for each level: 1 barely open, 2 normal, 3 wide open.
local MOUTHS_FEMALE = {
	{6, 9, 10},
	{10, 11, 12, 13},
	{12, 14, 16, 19}
}

local MOUTHS_MALE = {
	{8, 5, 14},
	{14, 13, 12, 11},
	{12, 10, 18, 15}
}

local MOUTH_COUNT = 20 -- there is an empty one after these
local CLOSE_CHANCE = 0.3 -- how often the mouth closes between two shapes
local MIN_DELAY, MAX_DELAY = 0.07, 0.13 -- seconds between two shapes

local models = {}

-- false for models without mouths, like the corrupted ones
local function GetMouthInfo(client)
	local model = client:GetModel()

	if (!model) then return false end

	if (models[model] == nil) then
		local group = client:FindBodygroupByName("Mouth")
		local info = false

		-- faceless models have the bodygroup too, but their mouths are empty
		if (!model:find("/noface/", 1, true) and group > -1 and client:GetBodygroupCount(group) >= MOUTH_COUNT) then
			info = {group = group, mouths = MOUTHS_FEMALE}

			for _, material in ipairs(client:GetMaterials()) do
				if (material:lower():find("adlermouth", 1, true)) then
					info.mouths = MOUTHS_MALE
					break
				end
			end
		end

		models[model] = info
	end

	return models[model]
end

-- How wide the mouth should be open right now, 0 is closed and nil means they aren't talking.
local function GetTalkLevel(client)
	if (client:IsSpeaking()) then
		local volume = client:VoiceVolume()

		-- our own volume is only known with voice_loopback on
		if (client == LocalPlayer() and volume <= 0) then
			return math.random() < CLOSE_CHANCE and 0 or 2
		end

		volume = volume * ix.config.Get("lipSyncVoiceSensitivity", 1)

		if (volume < 0.03) then
			return 0
		elseif (volume < 0.12) then
			return 1
		elseif (volume < 0.3) then
			return 2
		end

		return 3
	end

	if ((client.ixLipSyncEnd or 0) > CurTime()) then
		return math.random() < CLOSE_CHANCE and 0 or client.ixLipSyncLevel
	end
end

local function RestoreMouth(client)
	local previous = client.ixLipSyncPrevious

	if (!previous) then return end

	client.ixLipSyncPrevious = nil

	-- when it's something else by now, the server has changed it
	if (client:GetBodygroup(previous.group) == previous.shown) then
		client:SetBodygroup(previous.group, previous.own)
	end
end

net.Receive("ixLipSync", function()
	local client = net.ReadEntity()
	local time = net.ReadFloat()
	local level = net.ReadUInt(2)

	if (!IsValid(client)) then return end

	client.ixLipSyncEnd = CurTime() + time
	client.ixLipSyncLevel = level
	client.ixLipSyncReceived = CurTime()
end)

local function UpdateMouth(client)
	-- still there if the last frame was never finished
	RestoreMouth(client)

	if (!client:IsSpeaking() and (client.ixLipSyncEnd or 0) <= CurTime()) then
		client.ixLipSyncMouth = nil
		return
	end

	local info = GetMouthInfo(client)

	if (!info) then return end

	local own = client:GetBodygroup(info.group)

	-- they have no mouth
	if (own >= MOUTH_COUNT) then return end

	if ((client.ixLipSyncNext or 0) <= CurTime()) then
		local mouths = info.mouths[GetTalkLevel(client) or 0]
		local mouth

		if (mouths) then
			local index = math.random(#mouths)

			-- never the same one twice in a row
			if (mouths[index] == client.ixLipSyncMouth) then
				index = index % #mouths + 1
			end

			mouth = mouths[index]
		end

		-- nil is their own mouth, so they keep their expression between words
		client.ixLipSyncMouth = mouth
		client.ixLipSyncNext = CurTime() + math.Rand(MIN_DELAY, MAX_DELAY)
	end

	local mouth = client.ixLipSyncMouth

	if (mouth and mouth != own) then
		client.ixLipSyncPrevious = {group = info.group, own = own, shown = mouth}
		client:SetBodygroup(info.group, mouth)
	end
end

-- The mouths are only changed while a frame is drawn, and before any player is. Doing it in PrePlayerDraw is too late to rely on.
-- Things that read bodygroups outside of drawing, like the bodygroup editor, still get their own mouth.
function PLUGIN:PreRender()
	local bEnabled = ix.option.Get("lipSyncEnabled", true)

	for _, client in player.Iterator() do
		if (bEnabled and !client:IsDormant()) then
			UpdateMouth(client)
		else
			RestoreMouth(client)
		end
	end
end

function PLUGIN:PostRender()
	for _, client in player.Iterator() do
		RestoreMouth(client)
	end
end

-- Moves the mouth of the player you look at for 10 seconds, or your own, and prints what could be stopping it.
concommand.Add("ix_lipsync_test", function()
	local target = LocalPlayer():GetEyeTrace().Entity

	if (!IsValid(target) or !target:IsPlayer()) then
		target = LocalPlayer()
	end

	local info = GetMouthInfo(target)
	local received = target.ixLipSyncReceived

	print("[Lip Sync] Player: " .. target:Name() .. ", model: " .. tostring(target:GetModel()))
	print("[Lip Sync] Turned on in the settings: " .. tostring(ix.option.Get("lipSyncEnabled", true)))
	print("[Lip Sync] Mouth group: " .. (info and (info.group .. ", own mouth: " .. target:GetBodygroup(info.group)) or "none"))
	print("[Lip Sync] Last chat message: " .. (received and math.Round(CurTime() - received, 1) .. " seconds ago" or "never"))
	print("[Lip Sync] Voice: " .. tostring(target:IsSpeaking()) .. ", volume: " .. target:VoiceVolume())

	target.ixLipSyncEnd = CurTime() + 10
	target.ixLipSyncLevel = 3

	timer.Simple(1, function()
		if (IsValid(target)) then
			print("[Lip Sync] Mouth shown a second later: " .. tostring(target.ixLipSyncMouth or "own"))
		end
	end)
end)
