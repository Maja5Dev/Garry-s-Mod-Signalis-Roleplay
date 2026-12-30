
ITEM.name = "Signal generator"
ITEM.model = Model("models/props_lab/reciever01a.mdl")
ITEM.description = "A shortwave transmitter that repeats a recording on a set frequency. It has to be put down to broadcast."
ITEM.skin = 0

ITEM.width = 2
ITEM.height = 2

ITEM.weight = 3

local SWITCH_SOUND = "eternalis/items/interact/switch.wav"
local USE_DISTANCE = 96

-- Recordings anyone can pick. Admins can also type in the path of any other sound file.
ITEM.recordings = {
	{
		name = "Three note oddity",
		sound = "sound/eternalis/signalis_radio/tcp_d1_12_three_note_odditiy_irdial.mp3",
		length = 245
	},
	{
		name = "The Swedish rhapsody",
		sound = "sound/eternalis/signalis_radio/tcp_d1_01_the_swedish_rhapsody_irdial.mp3",
		length = 454
	},

	-- From cryptomuseum.com, recorded by Karsten Hansky. These are in the sound folder of this addon.
	{
		name = "G06 German lady (2014)",
		sound = "sound/eternalis/environment/radio/cm_g06_2014.mp3",
		length = 242,
		bDownload = true
	},
	{
		name = "G06 German lady (2019)",
		sound = "sound/eternalis/environment/radio/cm_g06_2019.mp3",
		length = 426,
		bDownload = true
	},
	{
		name = "S06 Russian man (2014)",
		sound = "sound/eternalis/environment/radio/cm_s06_2014.mp3",
		length = 30,
		bDownload = true
	},
	{
		name = "HM01 Cuban station (2013)",
		sound = "sound/eternalis/environment/radio/cm_hm01_2013.mp3",
		length = 67,
		bDownload = true
	},
	{
		name = "E11a English (2013)",
		sound = "sound/eternalis/environment/radio/cm_e11a_2013.mp3",
		length = 355,
		bDownload = true
	},
	{
		name = "S11a Russian (2014)",
		sound = "sound/eternalis/environment/radio/cm_s11a_2014.mp3",
		length = 420,
		bDownload = true
	},
	{
		name = "RDL Russian morse (2015)",
		sound = "sound/eternalis/environment/radio/cm_rdl_2015.mp3",
		length = 44,
		bDownload = true
	},
	{
		name = "V32 Farsi, jammed (2026)",
		sound = "sound/eternalis/environment/radio/cm_v32_2026_jammed.wav",
		length = 126,
		bDownload = true
	},
	{
		name = "V32 Farsi (2026)",
		sound = "sound/eternalis/environment/radio/cm_v32_2026.wav",
		length = 202,
		bDownload = true
	},
	{
		name = "Number station",
		bNumbers = true -- the sound is made out of the numbers that were typed in, see sh_number_station.lua
	}
}

-- Networked strings can't be longer than 511 bytes, and cutting a character in half adds a few
ITEM.maxTranscription = 500

-- The frequency range matches what the radio module can tune to
ITEM.limits = {
	frequency = {min = 50000, max = 250000},
	strength = {min = 0, max = 1},
	range = {min = 0, max = 50000},
	length = {min = 1, max = 1000}
}

function ITEM:IsEnabled()
	return self:GetData("enabled", false)
end

function ITEM:GetSettings()
	local recording = self.recordings[1]

	return {
		frequency = self:GetData("frequency", 84000),
		sound = self:GetData("sound", recording.sound),
		length = self:GetData("length", recording.length),
		burst = self:GetData("burst", true),
		strength = self:GetData("strength", 0.7),
		range = self:GetData("range", 10000),
		transcription = self:GetData("transcription", "")
	}
end

function ITEM:GetDescription()
	return self.description .. "\nFrequency: " .. self:GetSettings().frequency ..
		"\nIt is switched " .. (self:IsEnabled() and "on" or "off") .. "."
end

if (SERVER) then
	util.AddNetworkString("ixSignalGeneratorOpen")
	util.AddNetworkString("ixSignalGeneratorSave")

	for _, recording in ipairs(ITEM.recordings) do
		if (recording.bDownload) then
			resource.AddSingleFile(recording.sound)
		end
	end

	-- The broadcast is its own entity because every client has to know about it, while dropped items are only
	-- networked to nearby players. It's recreated on every change so radios stop playing the old recording.
	function ITEM:UpdateSignal(entity)
		if (IsValid(entity.ixRadioSignal)) then
			entity.ixRadioSignal:Remove()
		end

		entity.ixRadioSignal = nil

		if (!self:IsEnabled()) then
			return
		end

		local settings = self:GetSettings()
		local signal = ents.Create("signalis_radio_signal")

		signal.bAttached = true
		signal:SetPos(entity:GetPos())
		signal:SetParent(entity)
		signal:Spawn()

		signal:SetFrequency(settings.frequency)
		signal:SetSound(settings.sound)
		signal:SetLength(settings.length)
		signal:SetBurst(settings.burst)
		signal:SetStrength(settings.strength)
		signal:SetMaxDistance(settings.range)
		signal:SetTranscription(settings.transcription)

		entity:DeleteOnRemove(signal)
		entity.ixRadioSignal = signal
	end

	-- Runs when the item is dropped and when saved items are loaded after a restart
	function ITEM:OnEntityCreated(entity)
		self:UpdateSignal(entity)
	end

	function ITEM:SetEnabled(enabled)
		self:SetData("enabled", enabled)

		if (IsValid(self.entity)) then
			self:UpdateSignal(self.entity)
		end

		local source = IsValid(self.entity) and self.entity or self.player
		source:EmitSound(SWITCH_SOUND, 55, enabled and 100 or 90)
	end

	local function CanConfigure(client, item, entity)
		if (!client:Alive() or !client:GetCharacter()) then
			return false
		end

		if (IsValid(entity)) then
			return entity:GetPos():Distance(client:GetPos()) <= USE_DISTANCE
		end

		local inventory = item.invID != 0 and ix.item.inventories[item.invID]

		return inventory and inventory:OnCheckAccess(client) or false
	end

	net.Receive("ixSignalGeneratorSave", function(length, client)
		local itemID = net.ReadUInt(32)
		local frequency = net.ReadUInt(18)
		local strength = net.ReadFloat()
		local range = net.ReadUInt(16)
		local burst = net.ReadBool()
		local recordingID = net.ReadUInt(8) -- 0 keeps the current sound, unless an admin sent a custom one
		local customSound = string.Trim(net.ReadString())
		local customLength = net.ReadFloat()
		local transcription = net.ReadString()
		local numbers = net.ReadString()
		local melody = net.ReadUInt(4)
		local repeats = net.ReadUInt(2)
		local voice = net.ReadString()

		-- Only the generator this player opened last can be changed
		if (client.ixSignalGenerator != itemID) then
			return
		end

		client.ixSignalGenerator = nil

		local item = ix.item.instances[itemID]

		if (!item or item.uniqueID != "signal_generator") then
			return
		end

		local entity = item:GetEntity()

		if (!CanConfigure(client, item, entity)) then
			return
		end

		-- NaN gets through math.Clamp
		if (strength != strength or customLength != customLength) then
			return
		end

		local limits = item.limits
		local recording = item.recordings[recordingID]

		if (recording and recording.bNumbers) then
			transcription = "" -- made automatically from the numbers

			-- Without any numbers there is nothing to broadcast, so the current sound stays
			if (ix.numberStation.Normalize(numbers) != "") then
				item:SetData("sound", ix.numberStation.GetSound(numbers, melody, repeats, voice))
			end
		elseif (recording) then
			item:SetData("sound", recording.sound)
			item:SetData("length", recording.length)
		elseif (client:IsAdmin() and customSound != "" and #customSound <= 255) then
			item:SetData("sound", customSound)
			item:SetData("length", math.Clamp(customLength, limits.length.min, limits.length.max))
		end

		item:SetData("frequency", math.Clamp(frequency, limits.frequency.min, limits.frequency.max))
		item:SetData("strength", math.Clamp(strength, limits.strength.min, limits.strength.max))
		item:SetData("range", math.Clamp(range, limits.range.min, limits.range.max))
		item:SetData("burst", burst)
		item:SetData("transcription", utf8.force(string.Trim(transcription:sub(1, item.maxTranscription))))

		if (IsValid(entity)) then
			item:UpdateSignal(entity)
		end

		local source = IsValid(entity) and entity or client
		source:EmitSound(SWITCH_SOUND, 55, 110)
	end)
else
	net.Receive("ixSignalGeneratorOpen", function()
		local itemID = net.ReadUInt(32)
		local settings = net.ReadTable()

		if (IsValid(ix.gui.signalGenerator)) then
			ix.gui.signalGenerator:Remove()
		end

		ix.gui.signalGenerator = vgui.Create("ixSignalGenerator")
		ix.gui.signalGenerator:Setup(itemID, settings)
	end)
end

ITEM.functions.TurnOn = {
	name = "Turn on",
	icon = "icon16/transmit.png",
	OnRun = function(item)
		item:SetEnabled(true)
		return false
	end,
	OnCanRun = function(item)
		return !item:IsEnabled()
	end
}

ITEM.functions.TurnOff = {
	name = "Turn off",
	icon = "icon16/cross.png",
	OnRun = function(item)
		item:SetEnabled(false)
		return false
	end,
	OnCanRun = function(item)
		return item:IsEnabled()
	end
}

ITEM.functions.Configure = {
	name = "Configure",
	icon = "icon16/wrench.png",
	OnRun = function(item)
		local client = item.player

		client.ixSignalGenerator = item:GetID()

		net.Start("ixSignalGeneratorOpen")
			net.WriteUInt(item:GetID(), 32)
			net.WriteTable(item:GetSettings())
		net.Send(client)

		return false
	end
}
