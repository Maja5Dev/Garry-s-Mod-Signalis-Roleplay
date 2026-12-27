
PLUGIN.name = "Signalis Talk Sounds"
PLUGIN.author = "Maya"
PLUGIN.description = "Plays the signalis text sound while people talk."
PLUGIN.license = [[meow]]

ix.config.Add("SignalisTalkSoundsEnabled", true, "Enable the signalis talk sounds", nil, {
	category = "Signalis Talk Sounds"
})

ix.config.Add("SignalisTalkSoundVolume", 0.4, "Volume of the signalis talk sound", nil, {
	data = {min = 0.1, max = 1, decimals = 1},
	category = "Signalis Talk Sounds"
})

ix.config.Add("SignalisTalkSoundsSpeed", 0.075, "Speed of the signalis talk sounds", nil, {
	data = {min = 0.01, max = 0.5, decimals = 3},
	category = "Signalis Talk Sounds"
})

if SERVER then
	local function PlaySSound(client, pitch, sndLevel, volume)
		client:EmitSound("eternalis/ui/voice_text.wav", sndLevel, pitch, ix.config.Get("SignalisTalkSoundVolume", 0.4) * volume, CHAN_AUTO)
	end

	local function OnTalk(client, chatType, message, anonymous)
		if ix.config.Get("SignalisTalkSoundsEnabled", true) and
		(chatType == "ic" or chatType == "w" or chatType == "y" or chatType == "scream") then
			-- one sound for every word, longer words get one for every 6 characters
			local words = {}

			for _, word in ipairs(string.Explode(" ", message)) do
				for i = 1, math.max(#word, 1), 6 do
					table.insert(words, string.sub(word, i, i + 5))
				end
			end

			local pitch, speed = client:GetTalkPitchAndSpeed()

			client.sTalkInfo = {
				words = words,
				pitch = pitch,
				speed = speed,
				chatType = chatType,
				next = 0
			}
		end
	end

	local function OnTick()
		if ix.config.Get("SignalisTalkSoundsEnabled", true) then
			for _, client in ipairs(player.GetAll()) do
				-- the dead don't finish their sentences
				if client.sTalkInfo and !client:Alive() then
					client.sTalkInfo = nil
				end

				if client.sTalkInfo and client.sTalkInfo.next < CurTime() then
					local speed = ix.config.Get("SignalisTalkSoundsSpeed", 0.075) * (2 - client.sTalkInfo.speed)
					client.sTalkInfo.next = CurTime() + speed

					local sndLevel = 60
					local volume = 0.9
					if client.sTalkInfo.chatType == "y" then
						sndLevel = 75
						volume = 1.2

					elseif client.sTalkInfo.chatType == "scream" then
						-- Carries further and is louder than a yell.
						sndLevel = 85
						volume = 1.5

					elseif client.sTalkInfo.chatType == "w" then
						sndLevel = 45
					end


					PlaySSound(client, client.sTalkInfo.pitch, sndLevel, volume)

					-- remove the first word from the table
					table.remove(client.sTalkInfo.words, 1)

					-- if the word table is empty, remove the table
					if #client.sTalkInfo.words == 0 then
						client.sTalkInfo = nil
					end
				end
			end
		end
	end

	-- both check the config themselves, so it can be turned on without a restart
	hook.Add("PostPlayerSay", "SignalisTalkSounds_PostPlayerSay", OnTalk)
	hook.Add("Tick", "SignalisTalkSounds_Tick", OnTick)
end
