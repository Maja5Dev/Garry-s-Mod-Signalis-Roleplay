local PLUGIN = PLUGIN

local NPC = "eternalis/environment/npc/"
local RADIO = "eternalis/environment/radio/"
local METAL = "eternalis/environment/mechanics/metal/"

local FAR = {
	NPC .. "growl_far/growl_far_01.wav", NPC .. "growl_far/growl_far_02.wav", NPC .. "growl_far/growl_far_04.wav",
	NPC .. "growl_far/growl_far_06.wav", NPC .. "scream_far/scream_far_01.wav", NPC .. "scream_far/scream_far_03.wav",
	NPC .. "scream_far/scream_far_05.wav", NPC .. "scream_far/scream_far_06.wav"
}

-- with the phrase that describes it
local STATIONS = {
	{RADIO .. "tcp_d3_19_achtung_irdial.mp3", "horrorSpeakers1"},
	{RADIO .. "tcp_d2_24_german_lady_irdial.mp3", "horrorSpeakers1"},
	{RADIO .. "tcp_d3_31_spruchnummer_1_irdial.mp3", "horrorSpeakers1"},
	{RADIO .. "tcp_random_corrupted_communication.mp3", "horrorSpeakers2"},
	{RADIO .. "tcp_d3_17_3_note_interval_signal_irdial.mp3", "horrorSpeakers3"},

	-- Not used yet. They are in the sound folder of this addon, so players also need them (resource.AddFile or the
	-- content addon) before they get enabled. The ones ending in "voice" had their music cut out.
	-- {RADIO .. "tcp_d4_28_the_backwards_music_station_irdial.mp3", "horrorSpeakers2"},
	-- {RADIO .. "tcp_d4_32_the_buzzer_irdial.mp3", "horrorSpeakers2"},
	-- {RADIO .. "tcp_d3_08_magnetic_fields_voice_irdial.mp3", "horrorSpeakers1"},
	-- {RADIO .. "tcp_d3_16_tyrolean_voice_irdial.mp3", "horrorSpeakers1"}
}

local PIPES = {METAL .. "hit.wav", METAL .. "drop.wav", METAL .. "take.wav"}

-- quiet enough that you don't really notice them
local CREAKS = {
	"ambient/materials/metal_stress1.wav", "ambient/materials/metal_stress2.wav", "ambient/materials/metal_stress3.wav",
	"ambient/materials/metal_stress4.wav", "ambient/materials/metal_stress5.wav", "ambient/materials/metal_groan.wav"
}

local MESSAGE_COLOR = Color(170, 155, 150)

local dip -- {start, length, seed}
local wave -- {start, length}
local bSilent = false

-- the sounds come from the server's content, someone could be missing it
local function isInstalled(path)
	return file.Exists("sound/" .. path, "GAME")
end

local function isIndoors()
	local start = LocalPlayer():EyePos()

	return !util.TraceLine({
		start = start,
		endpos = start + Vector(0, 0, 8192),
		mask = MASK_SOLID_BRUSHONLY
	}).HitSky
end

local function playFading(path, volume, pitch, length)
	if !isInstalled(path) then return end

	local sound = CreateSound(LocalPlayer(), path)
	sound:PlayEx(0, pitch)
	sound:ChangeVolume(volume, 1)

	timer.Simple(length, function()
		sound:FadeOut(3)
	end)
end

local events = {}

function events.distant(origin, seed)
	playFading(FAR[seed % #FAR + 1], isIndoors() and 0.3 or 0.45, 85 + seed % 15, 8)
	util.ScreenShake(LocalPlayer():GetPos(), 0.6, 4, 2.5, 100)
end

-- moves over the ceiling in a straight line, faster at the end
function events.pipes(origin, seed)
	local direction = Angle(0, seed % 360, 0):Forward()
	local ceiling = util.TraceLine({
		start = origin,
		endpos = origin + Vector(0, 0, 400),
		mask = MASK_SOLID_BRUSHONLY
	}).HitPos

	local time = 0

	for i = 0, 11 do
		timer.Simple(time, function()
			local path = PIPES[(seed + i * 7) % #PIPES + 1]

			if isInstalled(path) then
				sound.Play(path, ceiling + direction * (i - 5) * 70, 72, 60 + (seed + i * 13) % 20, 0.6)
			end
		end)

		time = time + Lerp(i / 11, 0.75, 0.18)
	end
end

function events.powerdip(origin, seed)
	if !isIndoors() then return end

	dip = {start = CurTime(), length = 3.2, seed = seed}
	surface.PlaySound("ambient/energy/powerdown2.wav")
end

function events.speakers(origin, seed)
	local station = STATIONS[seed % #STATIONS + 1]

	playFading(station[1], 0.22, 92, 11)
	chat.AddText(MESSAGE_COLOR, L(station[2]))
end

function events.silence()
	local client = LocalPlayer()

	bSilent = true
	client:SetDSP(14)
	chat.AddText(MESSAGE_COLOR, L("horrorSilence"))

	timer.Create("ixHorrorSilence", 14, 1, function()
		bSilent = false

		-- the low health effects use the same one and take it away by themselves
		if IsValid(client) and !client.lastDSP then
			client:SetDSP(0)
		end
	end)

	timer.Simple(9, function()
		if isInstalled("lowhp/hbeat.wav") then
			surface.PlaySound("lowhp/hbeat.wav")
		end
	end)
end

function events.resonance()
	wave = {start = CurTime(), length = 5}

	playFading("eternalis/ui/long_transition.wav", 0.4, 90, 6)
	chat.AddText(MESSAGE_COLOR, L("horrorResonance"))
end

net.Receive("ixHorrorEvent", function()
	local event = events[net.ReadString()]
	local origin, seed = net.ReadVector(), net.ReadUInt(16)
	local client = LocalPlayer()

	if event and IsValid(client) and client:Alive() and client:GetCharacter() then
		event(origin, seed)
	end
end)

-- the facility is never completely quiet

local nextCreak = 0

timer.Create("ixHorrorAmbience", 5, 0, function()
	local client = LocalPlayer()
	if nextCreak > CurTime() or !IsValid(client) or !client.GetCharacter then return end

	nextCreak = CurTime() + math.Rand(50, 170)

	if bSilent or !client:Alive() or !client:GetCharacter() or !ix.option.Get("horrorAmbience", true) or !isIndoors() then return end

	local direction = VectorRand()
	direction.z = math.abs(direction.z)

	sound.Play(CREAKS[math.random(#CREAKS)], client:EyePos() + direction * math.Rand(500, 1000), 75, math.random(60, 85), 0.25)
end)

-- the screen

-- 1 is normal light. The lamps struggle a few times, then recover
local function getDipBrightness(time)
	local fraction = time / dip.length
	-- steps of a sixth of a second, slow enough to not be a strobe light
	local flicker = util.SharedRandom("ixHorrorDip", 0, 1, dip.seed + math.floor(time * 6) % 97)
	local depth = math.sin(fraction * math.pi)

	return 1 - depth * (ix.option.Get("sanityFlashes", true) and 0.45 + flicker * 0.4 or 0.6)
end

local colorModify = {
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0,
	["$pp_colour_mulr"] = 0,
	["$pp_colour_mulg"] = 0,
	["$pp_colour_mulb"] = 0
}

function PLUGIN:RenderScreenspaceEffects()
	if dip and CurTime() - dip.start > dip.length then dip = nil end
	if wave and CurTime() - wave.start > wave.length then wave = nil end
	if !dip and !wave then return end

	local light, red = 1, 0

	if dip then
		light = getDipBrightness(CurTime() - dip.start)
	end

	if wave then
		red = math.sin((CurTime() - wave.start) / wave.length * math.pi)
	end

	colorModify["$pp_colour_addr"] = red * 0.12
	colorModify["$pp_colour_brightness"] = -(1 - light) * 0.12 - red * 0.05
	colorModify["$pp_colour_contrast"] = light + red * 0.25
	colorModify["$pp_colour_colour"] = 1 - red * 0.8

	DrawColorModify(colorModify)

	if red > 0.05 then
		DrawMaterialOverlay("effects/water_warp01", red * 0.03)
	end
end

function PLUGIN:HUDPaintBackground()
	if !wave then return end

	local sanity = ix.plugin.Get("maya_sanity")

	if sanity then
		sanity:DrawStatic(math.sin(math.Clamp((CurTime() - wave.start) / wave.length, 0, 1) * math.pi) * 70, 40)
	end
end
