
local musicSystem = {
    lastMusic = nil,
    lastMusicName = nil,
    registeredMusic = {},
    musicInfo = {},
    songQueue = {},
    isMusicEnding = false,
    nextMusicCheck = 0,
    nextMusicPlay = 0
}

-- Reset the music information
local function ResetMusicInfo()
    musicSystem.musicInfo = {
        nextPlay = 0,
        volume = 1,
        length = 0,
        sound = nil,
    }
end

-- Reset the song queue
local function ResetSongQueue()
    musicSystem.songQueue = table.Copy(SIGNALIS_MUSIC_TRACKLIST)
end

ResetMusicInfo()
ResetSongQueue()

-- End the current music track properly
local function EndCurrentTrack()
    if musicSystem.lastMusic then
        musicSystem.lastMusic:Stop()
        musicSystem.registeredMusic[musicSystem.lastMusicName] = nil
        musicSystem.lastMusic = nil
        musicSystem.lastMusicName = nil
        musicSystem.isMusicEnding = true
        chat.AddText("Music has ended.")
    end
end

-- Refined function to calculate the next play time
local function CalculateNextPlayTime(length)
    -- Add a short randomized delay between tracks for natural flow
    local delay = math.random(20, 40) -- Random delay between 20 and 40 seconds
    return CurTime() + length + delay
end

-- Play a music track safely
local function PlayMusicTrack(fileName, defaultLength, volume)
    local sound
    if not musicSystem.registeredMusic[fileName] then
        sound = CreateSound(game.GetWorld(), fileName, nil)
        if not sound then
            chat.AddText("Error: Failed to load music track: " .. fileName)
            return nil
        end
        sound:SetSoundLevel(0)
        musicSystem.registeredMusic[fileName] = {sound, nil}
    else
        sound = musicSystem.registeredMusic[fileName][1]
    end

    if sound then
        -- it still counts as playing after the track has ended, and would not start again
        sound:Stop()
        sound:PlayEx(volume or 1, 100)

        -- Detect the duration of the track using SoundDuration
        local trackDuration = SoundDuration(fileName)
        if trackDuration and trackDuration > 0 then
            musicSystem.musicInfo.length = trackDuration
            musicSystem.nextMusicPlay = CalculateNextPlayTime(trackDuration)
        else
            musicSystem.musicInfo.length = defaultLength
            musicSystem.nextMusicPlay = CalculateNextPlayTime(defaultLength)
        end

        musicSystem.lastMusic = sound
        musicSystem.lastMusicName = fileName
        return sound
    else
        chat.AddText("Error: Unable to play music track: " .. fileName)
        return nil
    end
end

-- On the verge of breaking or worse (needs the sanity plugin) only the tense tracks play
local function PickTenseSong(client)
    if not client.GetSanityLevel or client:GetSanityLevel() > 2 then return end

    local songs = {}

    for _, song in ipairs(SIGNALIS_MUSIC_TRACKLIST) do
        if song.tense and song.sound ~= musicSystem.lastMusicName then
            table.insert(songs, song)
        end
    end

    return songs[math.random(#songs)]
end

-- Something else is playing its own music, for example the theme of a boss: fade ours out, and go on a while after it
local function WaitForOtherMusic()
    musicSystem.nextMusicPlay = CurTime() + 10

    if musicSystem.lastMusic then
        musicSystem.lastMusic:FadeOut(3)
        musicSystem.registeredMusic[musicSystem.lastMusicName] = nil
        musicSystem.lastMusic = nil
    end
end

-- Main music handling function
local function HandleMusic()
    -- Ensure the music system and options are enabled
    if not ix.config.Get("musicSystemEnabled", true) or not ix.option.Get("musicSystemEnabled", true) then return end

    if hook.Run("ShouldMuteMusic") then
        WaitForOtherMusic()
        return
    end

    local client = LocalPlayer()

    -- Perform checks periodically
    if client.Alive != nil and CurTime() > musicSystem.nextMusicCheck and client:Alive() and not client:IsBot() and client:Team() != TEAM_SPECTATOR then
        musicSystem.nextMusicCheck = CurTime() + 1

        -- Start playing music if nothing is playing and it's time to play the next track
        if musicSystem.nextMusicPlay < CurTime() then
            -- Every track has played once: start a fresh shuffle
            if #musicSystem.songQueue == 0 then
                ResetSongQueue()
            end

            local nextSong = PickTenseSong(client) or table.remove(musicSystem.songQueue, math.random(1, #musicSystem.songQueue))
            if nextSong then
                musicSystem.musicInfo = {
                    nextPlay = 0,
                    name = nextSong.name,
                    baseVolume = nextSong.volume,
                    volume = nextSong.volume * ix.option.Get("musicSystemVolume", 0.25),
                    length = nextSong.length,
                    sound = nextSong.sound,
                }
                PlayMusicTrack(musicSystem.musicInfo.sound, nextSong.length, musicSystem.musicInfo.volume)
                chat.AddText("Playing music: " .. musicSystem.musicInfo.name)
            end
        end
    end
end
hook.Add("Think", "Signalis_HandleMusic", HandleMusic)

-- Options for enabling/disabling the music system and controlling volume
local function isHidden()
    return not ix.config.Get("musicSystemEnabled")
end

ix.option.Add("musicSystemEnabled", ix.type.bool, true, {
    category = "Music",
    hidden = isHidden,
    OnChanged = function(oldValue, value)
        if not value then
            if musicSystem.lastMusic then
                EndCurrentTrack()
            end
        elseif oldValue ~= value then
            ResetMusicInfo()
            musicSystem.nextMusicPlay = 0
        end
    end
})

ix.option.Add("musicSystemVolume", ix.type.number, 0.25, {
    category = "Music", min = 0.1, max = 1, decimals = 2, hidden = isHidden,
    OnChanged = function(oldValue, value)
        if musicSystem.lastMusic then
            musicSystem.lastMusic:ChangeVolume((musicSystem.musicInfo.baseVolume or 1) * value, 3)
        end
    end
})
