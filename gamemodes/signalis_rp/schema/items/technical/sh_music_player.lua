
ITEM.name = "Music player"
ITEM.model = Model("models/eternalis/items/technical/musicplayer.mdl")
ITEM.description = "A portable music player with a built-in speaker."
ITEM.skin = 0

ITEM.width = 2
ITEM.height = 2

-- Lighter take/drop sounds than the metal technical items
ITEM.interactSounds = {take = "lift", drop = "put"}

local SOUND_PATH = "eternalis/items/musicbox/"
local BUTTON_SOUND = "eternalis/items/interact/switch.wav"

local VOLUME_STEP = 0.25
local VOLUME_MIN = 0.25
local VOLUME_DEFAULT = 0.75

-- Returns the inserted cassette's item table, if any
function ITEM:GetCassette()
	return ix.item.list[self:GetData("cassette", "")]
end

function ITEM:GetVolume()
	return self:GetData("volume", VOLUME_DEFAULT)
end

function ITEM:GetDescription()
	local description = self.description .. "\nVolume: " .. math.Round(self:GetVolume() * 100) .. "%"
	local cassette = self:GetCassette()

	if (cassette) then
		description = description .. "\nThere is a cassette inside: \"" .. cassette.song.name .. "\"."
	end

	return description
end

if (SERVER) then
	for _, fileName in ipairs({"cassette_insert.wav", "cassette_eject.wav"}) do
		resource.AddFile("sound/" .. SOUND_PATH .. fileName)
	end

	-- Every play gets its own token. The loop timer checks it first, so a player that was stopped, picked up or
	-- started again never gets a stale callback acting on it.
	local function StopMusic(entity)
		if (entity.ixMusicSound) then
			entity.ixMusicSound:Stop()
		end

		entity.ixMusicSound = nil
		entity.ixMusicToken = nil
		entity:SetNetVar("musicPlayerPlaying", nil)
	end

	-- The tapes are endless loops, so the song repeats until it's stopped
	local function PlaySong(entity, song, token)
		local sound = entity.ixMusicSound

		sound:Stop()
		sound:PlayEx(entity.ixMusicVolume, 100)

		timer.Simple(song.length, function()
			if (IsValid(entity) and entity.ixMusicToken == token) then
				PlaySong(entity, song, token)
			end
		end)
	end

	function ITEM:StartMusic(entity)
		local cassette = self:GetCassette()

		if (!cassette or entity.ixMusicToken) then
			return
		end

		local token = {}

		entity.ixMusicToken = token
		entity.ixMusicVolume = self:GetVolume()
		entity.ixMusicSound = CreateSound(entity, cassette.song.sound)
		entity.ixMusicSound:SetSoundLevel(65)
		entity:SetNetVar("musicPlayerPlaying", true)
		entity:CallOnRemove("ixMusicPlayer", StopMusic)

		PlaySong(entity, cassette.song, token)
	end

	function ITEM:StopMusic(entity)
		StopMusic(entity)
	end

	function ITEM:ChangeVolume(delta)
		local volume = math.Clamp(self:GetVolume() + delta, VOLUME_MIN, 1)
		local entity = self.entity

		self:SetData("volume", volume)

		if (IsValid(entity)) then
			entity.ixMusicVolume = volume

			if (entity.ixMusicSound) then
				entity.ixMusicSound:ChangeVolume(volume, 0.2)
			end
		end

		local source = IsValid(entity) and entity or self.player
		source:EmitSound(BUTTON_SOUND, 50, delta > 0 and 120 or 105)
	end

	-- Puts a cassette back in the player's inventory, or next to them if it's full
	function ITEM:ReturnCassette(client, uniqueID)
		if (!client:GetCharacter():GetInventory():Add(uniqueID)) then
			local source = IsValid(self.entity) and self.entity or client

			ix.item.Spawn(uniqueID, source:GetPos() + Vector(0, 0, 16))
		end
	end
end

local function IsPlaying(item)
	return IsValid(item.entity) and item.entity:GetNetVar("musicPlayerPlaying", false)
end

ITEM.functions.Play = {
	name = "Play",
	icon = "icon16/control_play.png",
	OnRun = function(item)
		item:StartMusic(item.entity)
		item.entity:EmitSound(BUTTON_SOUND, 55)
		return false
	end,
	OnCanRun = function(item)
		return IsValid(item.entity) and item:GetData("cassette") != nil and !IsPlaying(item)
	end
}

ITEM.functions.Stop = {
	name = "Stop",
	icon = "icon16/control_stop.png",
	OnRun = function(item)
		item:StopMusic(item.entity)
		item.entity:EmitSound(BUTTON_SOUND, 55, 90)
		return false
	end,
	OnCanRun = function(item)
		return IsPlaying(item)
	end
}

ITEM.functions.VolumeUp = {
	name = "Volume up",
	icon = "icon16/sound.png",
	OnRun = function(item)
		item:ChangeVolume(VOLUME_STEP)
		return false
	end,
	OnCanRun = function(item)
		return item:GetVolume() < 1
	end
}

ITEM.functions.VolumeDown = {
	name = "Volume down",
	icon = "icon16/sound_low.png",
	OnRun = function(item)
		item:ChangeVolume(-VOLUME_STEP)
		return false
	end,
	OnCanRun = function(item)
		return item:GetVolume() > VOLUME_MIN
	end
}

ITEM.functions.Eject = {
	name = "Eject cassette",
	icon = "icon16/control_eject.png",
	OnRun = function(item)
		local client = item.player
		local cassette = item:GetData("cassette")
		local source = IsValid(item.entity) and item.entity or client

		if (IsValid(item.entity)) then
			item:StopMusic(item.entity)
		end

		item:SetData("cassette", nil)
		item:ReturnCassette(client, cassette)
		source:EmitSound(SOUND_PATH .. "cassette_eject.wav", 60)

		return false
	end,
	OnCanRun = function(item)
		return item:GetData("cassette") != nil
	end
}

-- Drag a cassette onto the music player in the inventory to put it in, swapping out any tape already inside
ITEM.functions.combine = {
	OnRun = function(item, data)
		local client = item.player
		local cassette = ix.item.instances[data[1]]
		local oldCassette = item:GetData("cassette")

		item:SetData("cassette", cassette.uniqueID)
		cassette:Remove()

		if (oldCassette) then
			item:ReturnCassette(client, oldCassette)
		end

		client:EmitSound(SOUND_PATH .. "cassette_insert.wav", 60)

		return false
	end,
	OnCanRun = function(item, data)
		local cassette = data and ix.item.instances[data[1]]

		return !IsValid(item.entity) and cassette != nil and cassette.base == "base_cassettes"
	end
}
