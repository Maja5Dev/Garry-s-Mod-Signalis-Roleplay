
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

-- From quiet enough for one person to loud enough for a hall
local VOLUMES = {0.05, 0.1, 0.2, 0.35, 0.5, 0.75, 1}
local VOLUME_DEFAULT = 3
local SOUND_LEVEL = 80

-- Returns the inserted cassette's item table, if any
function ITEM:GetCassette()
	return ix.item.list[self:GetData("cassette", "")]
end

function ITEM:GetVolumeLevel()
	return self:GetData("volumeLevel", VOLUME_DEFAULT)
end

function ITEM:GetVolume()
	return VOLUMES[self:GetVolumeLevel()]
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

	util.AddNetworkString("ixMusicPlayerCassettes")
	util.AddNetworkString("ixMusicPlayerInsert")

	-- What is playing by item ID: the sound, what it comes from, and when the song starts over
	local playing = {}

	-- The music comes from the player lying on the ground, or from whoever carries it
	local function GetSource(item)
		local entity = item:GetEntity()

		if (IsValid(entity)) then
			return entity
		end

		local owner = item:GetOwner()

		if (IsValid(owner) and owner:Alive()) then
			return owner
		end
	end

	local function StopSound(id)
		local music = playing[id]

		music.sound:Stop()

		if (IsValid(music.source) and music.source:GetNetVar("musicPlayerPlaying") == id) then
			music.source:SetNetVar("musicPlayerPlaying", nil)
		end
	end

	-- The tapes are endless loops, so the song repeats until it's stopped
	local function PlaySong(item, source)
		local song = item:GetCassette().song
		-- everyone gets it, not only who is around when it starts
		local filter = RecipientFilter()
		filter:AddAllPlayers()

		local sound = CreateSound(source, song.sound, filter)
		sound:SetSoundLevel(SOUND_LEVEL)
		sound:PlayEx(item:GetVolume(), 100)

		playing[item.id] = {sound = sound, source = source, nextLoop = CurTime() + song.length}
		source:SetNetVar("musicPlayerPlaying", item.id)
	end

	timer.Create("ixMusicPlayers", 0.5, 0, function()
		for id, music in pairs(playing) do
			local item = ix.item.instances[id]
			local source = item and item:GetCassette() and GetSource(item)

			if (!source) then
				StopSound(id)
				playing[id] = nil
			-- picked up, dropped or given to someone, the song starts over there
			elseif (source != music.source or music.nextLoop < CurTime()) then
				StopSound(id)
				PlaySong(item, source)
			-- nobody listens to two at once
			elseif (source:GetNetVar("musicPlayerPlaying") != id) then
				StopSound(id)
				playing[id] = nil
			end
		end
	end)

	function ITEM:IsPlaying()
		return playing[self.id] != nil
	end

	function ITEM:StartMusic()
		local source = GetSource(self)

		if (source and self:GetCassette() and !self:IsPlaying()) then
			PlaySong(self, source)
		end
	end

	function ITEM:StopMusic()
		if (self:IsPlaying()) then
			StopSound(self.id)
			playing[self.id] = nil
		end
	end

	function ITEM:OnRemoved()
		self:StopMusic()
	end

	function ITEM:ChangeVolume(delta)
		self:SetData("volumeLevel", math.Clamp(self:GetVolumeLevel() + delta, 1, #VOLUMES))

		if (self:IsPlaying()) then
			playing[self.id].sound:ChangeVolume(self:GetVolume(), 0.2)
		end

		local source = IsValid(self.entity) and self.entity or self.player
		source:EmitSound(BUTTON_SOUND, 50, delta > 0 and 120 or 105)
	end

	-- Swaps out any tape already inside
	function ITEM:InsertCassette(client, cassette)
		local oldCassette = self:GetData("cassette")
		local source = IsValid(self.entity) and self.entity or client
		local bPlaying = self:IsPlaying()

		self:StopMusic()
		self:SetData("cassette", cassette.uniqueID)
		cassette:Remove()

		if (oldCassette) then
			self:ReturnCassette(client, oldCassette)
		end

		if (bPlaying) then
			self:StartMusic()
		end

		source:EmitSound(SOUND_PATH .. "cassette_insert.wav", 60)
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
	if (SERVER) then
		return item:IsPlaying()
	end

	if (IsValid(item.entity)) then
		return item.entity:GetNetVar("musicPlayerPlaying") != nil
	end

	return LocalPlayer():GetNetVar("musicPlayerPlaying") == item.id
end

local function EmitButtonSound(item, pitch)
	local source = IsValid(item.entity) and item.entity or item.player
	source:EmitSound(BUTTON_SOUND, 55, pitch)
end

ITEM.functions.Play = {
	name = "Play",
	icon = "icon16/control_play.png",
	OnRun = function(item)
		item:StartMusic()
		EmitButtonSound(item)
		return false
	end,
	OnCanRun = function(item)
		return item:GetData("cassette") != nil and !IsPlaying(item)
	end
}

ITEM.functions.Stop = {
	name = "Stop",
	icon = "icon16/control_stop.png",
	OnRun = function(item)
		item:StopMusic()
		EmitButtonSound(item, 90)
		return false
	end,
	OnCanRun = function(item)
		return IsPlaying(item)
	end
}

-- Lists the cassettes they carry. The menu of a music player on the ground only knows the kind of item, so the server
-- tells the client which one it is
ITEM.functions.Insert = {
	name = "Insert cassette",
	icon = "icon16/cd_add.png",
	OnRun = function(item)
		net.Start("ixMusicPlayerCassettes")
			net.WriteUInt(item.id, 32)
		net.Send(item.player)

		return false
	end
}

ITEM.functions.VolumeUp = {
	name = "Volume up",
	icon = "icon16/sound.png",
	OnRun = function(item)
		item:ChangeVolume(1)
		return false
	end,
	OnCanRun = function(item)
		return item:GetVolumeLevel() < #VOLUMES
	end
}

ITEM.functions.VolumeDown = {
	name = "Volume down",
	icon = "icon16/sound_low.png",
	OnRun = function(item)
		item:ChangeVolume(-1)
		return false
	end,
	OnCanRun = function(item)
		return item:GetVolumeLevel() > 1
	end
}

ITEM.functions.Eject = {
	name = "Eject cassette",
	icon = "icon16/control_eject.png",
	OnRun = function(item)
		local client = item.player
		local cassette = item:GetData("cassette")
		local source = IsValid(item.entity) and item.entity or client

		item:StopMusic()
		item:SetData("cassette", nil)
		item:ReturnCassette(client, cassette)
		source:EmitSound(SOUND_PATH .. "cassette_eject.wav", 60)

		return false
	end,
	OnCanRun = function(item)
		return item:GetData("cassette") != nil
	end
}

-- Drag a cassette onto the music player in the inventory to put it in
ITEM.functions.combine = {
	OnRun = function(item, data)
		item:InsertCassette(item.player, ix.item.instances[data[1]])

		return false
	end,
	OnCanRun = function(item, data)
		local cassette = data and ix.item.instances[data[1]]

		return !IsValid(item.entity) and cassette != nil and cassette.base == "base_cassettes"
	end
}

if (SERVER) then
	net.Receive("ixMusicPlayerInsert", function(length, client)
		local item = ix.item.instances[net.ReadUInt(32)]
		local cassette = ix.item.instances[net.ReadUInt(32)]

		if (!client:GetCharacter() or !client:Alive()) then return end
		if (!item or item.uniqueID != "music_player" or !cassette or cassette.base != "base_cassettes") then return end
		if (cassette:GetOwner() != client) then return end

		local entity = item:GetEntity()

		if (IsValid(entity)) then
			if (entity:GetPos():Distance(client:GetPos()) > 96) then return end
		elseif (item:GetOwner() != client) then
			return
		end

		item.entity = entity
		item:InsertCassette(client, cassette)
		item.entity = nil
	end)
else
	net.Receive("ixMusicPlayerCassettes", function()
		local itemID = net.ReadUInt(32)
		local cassettes = {}

		for _, item in pairs(LocalPlayer():GetCharacter():GetInventory():GetItems()) do
			if (item.base == "base_cassettes" and item.song) then
				cassettes[#cassettes + 1] = item
			end
		end

		if (#cassettes == 0) then
			ix.util.Notify("You don't have any cassettes with you.")
			return
		end

		local frame = vgui.Create("DFrame")
		frame:SetTitle("Insert cassette")
		frame:SetSize(ScrW() * 0.2, ScrH() * 0.3)
		frame:Center()
		frame:MakePopup()

		local list = frame:Add("DScrollPanel")
		list:Dock(FILL)

		for _, item in SortedPairsByMemberValue(cassettes, "name") do
			local button = list:Add("DButton")
			button:Dock(TOP)
			button:DockMargin(0, 0, 0, 4)
			button:SetTall(32)
			button:SetText(item.song.name)
			button.DoClick = function()
				net.Start("ixMusicPlayerInsert")
					net.WriteUInt(itemID, 32)
					net.WriteUInt(item.id, 32)
				net.SendToServer()

				frame:Close()
			end
		end
	end)
end
