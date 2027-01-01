local PLUGIN = PLUGIN

PLUGIN.name = "Event Sounds"
PLUGIN.author = "Maya"
PLUGIN.description = "Lets admins play any sound file for everyone, one player or everyone around them."

local FADE_TIME = 2

ix.lang.AddTable("english", {
	cmdPlaySound = "Play a sound for everyone, for example eternalis/environment/intercom_chime.wav. The volume goes up to 100.",
	cmdPlaySoundTarget = "Play a sound for one player. The volume goes up to 100.",
	cmdPlaySoundArea = "Play a sound for everyone within this many units of you. The volume goes up to 100.",
	cmdStopSounds = "Fade out all sounds that were started with these commands.",
	eventSoundMissing = "There is no sound file called %s.",
	optEventSoundVolume = "Event sound volume",
	optdEventSoundVolume = "How loud the sounds are that admins play during events."
})

ix.option.Add("eventSoundVolume", ix.type.number, 100, {
	category = "Sound Effects", min = 0, max = 100, decimals = 0
})

if (SERVER) then
	util.AddNetworkString("ixEventSound")
	util.AddNetworkString("ixEventSoundStop")

	ix.log.AddType("eventSound", function(client, path, target)
		return string.format("%s played %s for %s", client:Name(), path, target)
	end)

	-- Returns a phrase and its argument if the file doesn't exist. receivers is a player or a table of them.
	function PLUGIN:PlayEventSound(receivers, path, volume)
		path = path:gsub("\\", "/"):gsub("^/*sound/", "")

		if (path:find("..", 1, true) or !file.Exists("sound/" .. path, "GAME")) then
			return "@eventSoundMissing", path
		end

		net.Start("ixEventSound")
			net.WriteString(path)
			net.WriteFloat(math.Clamp(volume or 100, 0, 100) / 100)
		net.Send(receivers)
	end
end

local OPTIONAL_NUMBER = bit.bor(ix.type.number, ix.type.optional)

local function Play(client, receivers, path, volume, target)
	local phrase, argument = PLUGIN:PlayEventSound(receivers, path, volume)

	if (phrase) then
		return phrase, argument
	end

	ix.log.Add(client, "eventSound", path, target)
end

ix.command.Add("PlaySound", {
	description = "@cmdPlaySound",
	adminOnly = true,
	arguments = {ix.type.string, OPTIONAL_NUMBER},
	OnRun = function(self, client, path, volume)
		return Play(client, player.GetAll(), path, volume, "everyone")
	end
})

ix.command.Add("PlaySoundTarget", {
	description = "@cmdPlaySoundTarget",
	adminOnly = true,
	arguments = {ix.type.player, ix.type.string, OPTIONAL_NUMBER},
	OnRun = function(self, client, target, path, volume)
		return Play(client, target, path, volume, target:Name())
	end
})

ix.command.Add("PlaySoundArea", {
	description = "@cmdPlaySoundArea",
	adminOnly = true,
	arguments = {ix.type.number, ix.type.string, OPTIONAL_NUMBER},
	OnRun = function(self, client, radius, path, volume)
		local receivers = {}

		for _, v in ipairs(player.GetAll()) do
			if (v:GetPos():DistToSqr(client:GetPos()) <= radius * radius) then
				receivers[#receivers + 1] = v
			end
		end

		return Play(client, receivers, path, volume, #receivers .. " players nearby")
	end
})

ix.command.Add("StopSounds", {
	description = "@cmdStopSounds",
	adminOnly = true,
	OnRun = function(self, client)
		net.Start("ixEventSoundStop")
		net.Broadcast()
	end
})

if (CLIENT) then
	-- they stop when nothing refers to them any more
	PLUGIN.sounds = PLUGIN.sounds or {}

	net.Receive("ixEventSound", function()
		local path, volume = net.ReadString(), net.ReadFloat()
		local requested = RealTime()

		sound.PlayFile("sound/" .. path, "noplay", function(channel, _, errorName)
			if (!IsValid(channel)) then
				MsgC(Color(255, 100, 100), "Failed to play event sound " .. path .. " (" .. tostring(errorName) .. ")\n")
				return
			end

			-- stopped while it was loading
			if ((PLUGIN.stopTime or 0) > requested) then
				channel:Stop()
				return
			end

			channel:SetVolume(volume * ix.option.Get("eventSoundVolume", 100) / 100)
			channel:Play()

			PLUGIN.sounds[#PLUGIN.sounds + 1] = {channel = channel, volume = volume}
		end)
	end)

	net.Receive("ixEventSoundStop", function()
		PLUGIN.stopTime = RealTime()

		for _, info in ipairs(PLUGIN.sounds) do
			info.fadeStart = info.fadeStart or PLUGIN.stopTime
		end
	end)

	function PLUGIN:Think()
		for i = #self.sounds, 1, -1 do
			local info = self.sounds[i]
			local channel = info.channel
			local fade = info.fadeStart and math.max(1 - (RealTime() - info.fadeStart) / FADE_TIME, 0) or 1

			if (!IsValid(channel) or channel:GetState() == GMOD_CHANNEL_STOPPED or fade <= 0) then
				if (IsValid(channel)) then
					channel:Stop()
				end

				table.remove(self.sounds, i)
				continue
			end

			channel:SetVolume(info.volume * fade * ix.option.Get("eventSoundVolume", 100) / 100)
		end
	end
end
