-- The tracks are audio channels instead of normal game sounds, because those can't be paused.
local musicSystem = {
    channel = nil, -- the track that is loaded, it stops if this reference is lost
    song = nil, -- its entry in the tracklist
    loading = nil, -- the song that is still being loaded
    history = {}, -- what played before it, for going back
    songQueue = {},
    nextMusicCheck = 0,
    nextMusicPlay = 0
}

local HISTORY_SIZE = 20
-- going back restarts the track, unless it has only played for this many seconds
local RESTART_TIME = 3
local FADE_TIME = 3

-- Whether the server and the player both have the music turned on
local function IsMusicEnabled()
    return ix.config.Get("musicSystemEnabled", true) and ix.option.Get("musicSystemEnabled", true)
end

local function GetSongVolume(song)
    return (song.volume or 1) * ix.option.Get("musicSystemVolume", 0.25)
end

-- Forget the current track, and stop it unless something else takes care of that
local function StopTrack(bKeepPlaying)
    if IsValid(musicSystem.channel) and not bKeepPlaying then
        musicSystem.channel:Stop()
    end

    musicSystem.channel = nil
    musicSystem.song = nil
    musicSystem.loading = nil
end

local function PlaySong(song, bAnnounce)
    StopTrack()
    musicSystem.loading = song

    -- noblock is needed to jump to another part of the track
    sound.PlayFile("sound/" .. song.sound, "noplay noblock", function(channel, _, errorName)
        -- something else was picked or the music was turned off while it was loading
        if musicSystem.loading ~= song or musicSystem.channel then
            if IsValid(channel) then
                channel:Stop()
            end

            return
        end

        musicSystem.loading = nil

        if not IsValid(channel) then
            MsgC(Color(255, 100, 100), "Failed to load music track " .. song.sound .. " (" .. tostring(errorName) .. ")\n")
            musicSystem.nextMusicPlay = CurTime() + 30
            return
        end

        channel:SetVolume(GetSongVolume(song))
        channel:Play()

        musicSystem.channel = channel
        musicSystem.song = song

        if bAnnounce then
            chat.AddText("Playing music: " .. song.name)
        end
    end)
end

-- On the verge of breaking or worse (needs the sanity plugin) only the tense tracks play
local function PickTenseSong(client)
    if not client.GetSanityLevel or client:GetSanityLevel() > 2 then return end

    local last = musicSystem.history[#musicSystem.history]
    local songs = {}

    for _, song in ipairs(SIGNALIS_MUSIC_TRACKLIST) do
        if song.tense and song ~= last then
            table.insert(songs, song)
        end
    end

    return songs[math.random(#songs)]
end

-- Remember the current track, so it can be gone back to
local function AddToHistory()
    if not musicSystem.song then return end

    table.insert(musicSystem.history, musicSystem.song)

    if #musicSystem.history > HISTORY_SIZE then
        table.remove(musicSystem.history, 1)
    end
end

local function PlayNextSong(bAnnounce)
    AddToHistory()

    -- Every track has played once: start a fresh shuffle
    if #musicSystem.songQueue == 0 then
        musicSystem.songQueue = table.Add({}, SIGNALIS_MUSIC_TRACKLIST)
    end

    local song = PickTenseSong(LocalPlayer()) or table.remove(musicSystem.songQueue, math.random(#musicSystem.songQueue))

    if song then
        PlaySong(song, bAnnounce)
    end
end

-- Something else is playing its own music, for example the theme of a boss: fade ours out, and go on a while after it
local function WaitForOtherMusic()
    musicSystem.nextMusicPlay = CurTime() + 10
    musicSystem.loading = nil

    local channel = musicSystem.channel
    if not channel then return end

    AddToHistory()
    StopTrack(true)

    if not IsValid(channel) then return end

    local name = "SignalisMusicFade" .. tostring(channel)
    local volume, start = channel:GetVolume(), RealTime()

    timer.Create(name, 0.05, 0, function()
        local fraction = (RealTime() - start) / FADE_TIME

        if not IsValid(channel) then
            timer.Remove(name)
        elseif fraction >= 1 then
            channel:Stop()
            timer.Remove(name)
        else
            channel:SetVolume(volume * (1 - fraction))
        end
    end)
end

-- Main music handling function
local function HandleMusic()
    -- Ensure the music system and options are enabled
    if not IsMusicEnabled() then
        -- turned off by the server
        if musicSystem.channel or musicSystem.loading then
            StopTrack()
        end

        return
    end

    if hook.Run("ShouldMuteMusic") then
        WaitForOtherMusic()
        return
    end

    local channel = musicSystem.channel

    if channel then
        -- The track has ended, add a short randomized delay before the next one for natural flow
        if not IsValid(channel) or channel:GetState() == GMOD_CHANNEL_STOPPED then
            AddToHistory()
            StopTrack()
            musicSystem.nextMusicPlay = CurTime() + math.random(20, 40)
        end

        return
    end

    if musicSystem.loading then return end

    local client = LocalPlayer()

    -- Perform checks periodically
    if client.Alive != nil and CurTime() > musicSystem.nextMusicCheck and client:Alive() and not client:IsBot() and client:Team() != TEAM_SPECTATOR then
        musicSystem.nextMusicCheck = CurTime() + 1

        -- Start playing music if it's time to play the next track
        if musicSystem.nextMusicPlay < CurTime() then
            PlayNextSong(true)
        end
    end
end
hook.Add("Think", "Signalis_HandleMusic", HandleMusic)

-- For menus that control the music
ix.music = ix.music or {}

-- The entry of the tracklist that is playing, paused or loading, or nil between two tracks
function ix.music.GetSong()
    return musicSystem.song or musicSystem.loading
end

function ix.music.IsPlaying()
    return IsValid(musicSystem.channel) and musicSystem.channel:GetState() ~= GMOD_CHANNEL_PAUSED
end

-- Position and length of the current track in seconds
function ix.music.GetProgress()
    local channel = musicSystem.channel
    if not IsValid(channel) then return 0, 0 end

    return math.max(channel:GetTime(), 0), math.max(channel:GetLength(), 0)
end

-- Nothing can be played while it is turned off, or while something else plays its own music
function ix.music.CanControl()
    return IsMusicEnabled() and not hook.Run("ShouldMuteMusic")
end

-- Pause or go on, between two tracks this starts the next one right away
function ix.music.Toggle()
    if not ix.music.CanControl() or musicSystem.loading then return end

    local channel = musicSystem.channel

    if not IsValid(channel) then
        PlayNextSong()
    elseif channel:GetState() == GMOD_CHANNEL_PAUSED then
        channel:Play()
    else
        channel:Pause()
    end
end

function ix.music.Next()
    if ix.music.CanControl() then
        PlayNextSong()
    end
end

function ix.music.Previous()
    if not ix.music.CanControl() then return end

    local position = ix.music.GetProgress()
    local song = musicSystem.song

    if not song or position < RESTART_TIME then
        song = table.remove(musicSystem.history) or song
    end

    if song then
        PlaySong(song)
    end
end

-- fraction is from 0 to 1
function ix.music.Seek(fraction)
    if not ix.music.CanControl() or not IsValid(musicSystem.channel) then return end

    -- not to the very end, some formats can't do that
    musicSystem.channel:SetTime(math.max(musicSystem.channel:GetLength() - 0.5, 0) * math.Clamp(fraction, 0, 1))
end

-- Options for enabling/disabling the music system and controlling volume
local function isHidden()
    return not ix.config.Get("musicSystemEnabled")
end

ix.option.Add("musicSystemEnabled", ix.type.bool, true, {
    category = "Music",
    hidden = isHidden,
    OnChanged = function(oldValue, value)
        if not value then
            if musicSystem.channel then
                chat.AddText("Music has ended.")
            end

            StopTrack()
        elseif oldValue ~= value then
            musicSystem.nextMusicPlay = 0
        end

        hook.Run("MusicSystemToggled", value)
    end
})

ix.option.Add("musicSystemVolume", ix.type.number, 0.25, {
    category = "Music", min = 0.1, max = 1, decimals = 2, hidden = isHidden,
    OnChanged = function(oldValue, value)
        if IsValid(musicSystem.channel) then
            musicSystem.channel:SetVolume((musicSystem.song.volume or 1) * value)
        end
    end
})
