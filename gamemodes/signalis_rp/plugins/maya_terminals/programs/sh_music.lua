local PLUGIN = PLUGIN

local PROGRAM = {name = "terminalProgramMusic", icon = "music"}

local VOLUME_STEP = 0.25
local VOLUME_MIN = 0.25
local VOLUME_DEFAULT = 0.75

if (SERVER) then
	local SOUND_LEVEL = 70

	local function GetVolume(terminal)
		return terminal.musicVolume or VOLUME_DEFAULT
	end

	-- Plays a track and then every one after it. Each play makes its own table, so the timer of a track that was stopped or
	-- skipped can tell that it isn't the current one anymore.
	local function PlayTrack(terminal, position)
		local tracks = PLUGIN:GetTracks()

		if (#tracks == 0) then return end

		local info = tracks[(position - 1) % #tracks + 1]
		local track = {id = info.id}

		terminal:StopMusic()
		terminal.musicTrack = track
		terminal.musicSound = CreateSound(terminal, info.song.sound)
		terminal.musicSound:SetSoundLevel(SOUND_LEVEL)
		terminal.musicSound:PlayEx(GetVolume(terminal), 100)

		timer.Simple(info.song.length, function()
			if (IsValid(terminal) and terminal.musicTrack == track) then
				PlayTrack(terminal, position + 1)
				PLUGIN:RefreshTerminal(terminal)
			end
		end)
	end

	function PROGRAM.GetState(terminal)
		return {
			track = terminal.musicTrack and terminal.musicTrack.id,
			volume = math.Round(GetVolume(terminal) * 100)
		}
	end

	function PROGRAM.OnEject(terminal)
		terminal:StopMusic()
	end

	local function ChangeVolume(terminal, delta)
		terminal.musicVolume = math.Clamp(GetVolume(terminal) + delta, VOLUME_MIN, 1)

		if (terminal.musicSound) then
			terminal.musicSound:ChangeVolume(terminal.musicVolume, 0.2)
		end
	end

	PROGRAM.actions = {
		play = function(terminal, _, id)
			for position, info in ipairs(PLUGIN:GetTracks()) do
				if (info.id == id) then
					PlayTrack(terminal, position)
					break
				end
			end
		end,
		stop = function(terminal)
			terminal:StopMusic()
		end,
		louder = function(terminal)
			ChangeVolume(terminal, VOLUME_STEP)
		end,
		quieter = function(terminal)
			ChangeVolume(terminal, -VOLUME_STEP)
		end
	}
else
	function PROGRAM.Build(panel, state)
		local row = panel:Add("Panel")
		row:Dock(BOTTOM)
		row:DockMargin(0, 12, 0, 0)
		row:SetTall(40)

		PLUGIN:AddTerminalButton(row, L("musicStop"), function()
			PLUGIN:SendTerminalAction("stop")
		end):Dock(LEFT)

		PLUGIN:AddTerminalButton(row, "+", function()
			PLUGIN:SendTerminalAction("louder")
		end):Dock(RIGHT)

		panel.volume = row:Add("DLabel")
		panel.volume:Dock(RIGHT)
		panel.volume:SetWide(200)
		panel.volume:SetContentAlignment(5)
		panel.volume:SetFont("ixTerminalText")
		panel.volume:SetTextColor(PLUGIN.colors.text)

		PLUGIN:AddTerminalButton(row, "-", function()
			PLUGIN:SendTerminalAction("quieter")
		end):Dock(RIGHT)

		panel.playing = PLUGIN:AddTerminalText(panel, "", PLUGIN.colors.accent)
		panel.playing:DockMargin(0, 0, 0, 12)

		local list = PLUGIN:AddTerminalList(panel)
		list:Dock(FILL)

		panel.tracks = {}

		for _, info in ipairs(PLUGIN:GetTracks()) do
			local time = string.format("%d:%02d", math.floor(info.song.length / 60), info.song.length % 60)
			local button = PLUGIN:AddTerminalButton(list, info.song.name .. "   " .. time, function()
				PLUGIN:SendTerminalAction("play", info.id)
			end)

			button:Dock(TOP)
			button:DockMargin(0, 0, 0, 4)
			button.bLeft = true
			button.icon = "music"
			panel.tracks[info.id] = button
		end

		PROGRAM.Update(panel, state)
	end

	-- The buttons stay, so the list doesn't scroll back up with every click
	function PROGRAM.Update(panel, state)
		local item = ix.item.list[state.track or ""]

		panel.playing:SetText(item and L("musicPlaying", item.song.name) or L("musicSilent"))
		panel.volume:SetText(L("musicVolume", state.volume))

		for id, button in pairs(panel.tracks) do
			button.bActive = id == state.track
		end
	end
end

PLUGIN:RegisterProgram("music", PROGRAM)
