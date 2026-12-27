local PLUGIN = PLUGIN

-- What low sanity makes you see and hear, nobody else notices any of it.
-- Breach 2's own sounds are used when its content is installed, the others come with Half-Life 2.

local function numbered(format, first, last)
	local sounds = {}

	for i = first, last do
		sounds[#sounds + 1] = format:format(i)
	end

	return sounds
end

local soundSets = {
	footsteps = {
		breach = numbered("breach2/steps/Step%d.mp3", 1, 8),
		fallback = numbered("player/footsteps/concrete%d.wav", 1, 4)
	},
	noises = {
		breach = {
			"breach2/173sound1.ogg", "breach2/173sound2.ogg", "breach2/173sound3.ogg",
			"breach2/items/keycarduse1.ogg", "breach2/items/keycarduse2.ogg", "breach2/Button2.ogg",
			"breach2/scp/173/NeckSnap1.ogg", "breach2/scp/173/NeckSnap2.ogg",
			"breach2/scp/106/Breathing.ogg", "breach2/scp/106/Corrosion1.ogg",
			"breach2/scp/106/Decay0.ogg", "breach2/scp/106/Laugh.ogg"
		},
		fallback = {
			"npc/stalker/stalker_scream1.wav", "npc/stalker/stalker_scream2.wav",
			"npc/stalker/stalker_scream3.wav", "npc/stalker/stalker_scream4.wav",
			"physics/metal/metal_box_strain1.wav", "physics/metal/metal_box_strain2.wav",
			"physics/metal/metal_box_strain3.wav", "ambient/materials/metal_stress1.wav",
			"ambient/materials/metal_stress3.wav", "ambient/creatures/town_moan1.wav"
		}
	},
	ambient = {
		breach = {"breach2/horror/insanityambient.ogg", "breach2/horror/insane3.ogg"},
		fallback = numbered("ambient/levels/citadel/strange_talk%d.wav", 1, 11)
	},
	attack = {
		breach = {"breach2/horror/insanityambient.ogg"},
		fallback = numbered("ambient/atmosphere/cave_hit%d.wav", 1, 6)
	},
	breath = {
		breach = {"breach2/horror/breath.wav"},
		fallback = {"eternalis/player/breathing/breathing_female.wav"}
	},
	flies = {
		breach = {},
		fallback = numbered("ambient/creatures/flies%d.wav", 1, 5)
	}
}

local function getInstalled(sounds)
	local installed = {}

	for _, path in ipairs(sounds) do
		if file.Exists("sound/" .. path, "GAME") then
			installed[#installed + 1] = path
		end
	end

	return installed
end

PLUGIN.GetInstalledSounds = getInstalled

-- nil when none of them are installed
local function pickSound(name)
	local set = soundSets[name]

	if !set.installed then
		set.installed = getInstalled(set.breach)

		if #set.installed == 0 then
			set.installed = getInstalled(set.fallback)
		end
	end

	return set.installed[math.random(#set.installed)]
end

local function playAt(name, position, level)
	local path = pickSound(name)

	if path then
		sound.Play(path, position, level, 100, 1)
	end
end

local function playInHead(name)
	local path = pickSound(name)

	if path then
		surface.PlaySound(path)
	end
end

local ATTACK_LENGTH = 12
local FORCED_ATTACK_LENGTH = 1
local FORCED_ATTACK_RANGE = 300

local attackEnd = 0
local forcedTarget
local forcedEnd = 0

-- someone walking behind you
local function Footsteps(client)
	local angles = Angle(0, client:EyeAngles().y + math.random(-40, 40), 0)

	playAt("footsteps", client:GetPos() - angles:Forward() * 2000, 150)
end

-- blood on the walls
local function Blood(client)
	local start = client:GetPos() + Vector(0, 0, 50)
	local trace = util.TraceLine({
		start = start,
		endpos = start + VectorRand() * 10000,
		mask = MASK_SOLID_BRUSHONLY
	})

	if !trace.Hit or trace.HitSky then return end

	util.Decal("Blood", trace.HitPos + trace.HitNormal, trace.HitPos - trace.HitNormal)

	if math.random(1, 12) == 7 then
		playAt("flies", trace.HitPos, 100)
	end
end

-- something right next to you, sometimes you turn around to look for it
local function Noise(client)
	playAt("noises", client:GetPos() + Vector(math.random(-400, 400), math.random(-400, 400), 20), 100)

	if math.random(1, 3) == 2 and ix.option.Get("sanityScreenEffects", true) and !client:InVehicle() then
		client:SetEyeAngles(Angle(client:EyeAngles().p, math.random(-179, 179), 0))
	end
end

local function Ambient()
	if math.random(1, 4) != 4 then
		playInHead("ambient")
	end
end

local breath

local function Breath(client)
	local path = pickSound("breath")
	if !path or attackEnd > CurTime() or math.random(1, 3) == 3 then return end

	if breath then
		breath:Stop()
	end

	-- stopped by hand, breathing sounds can be made to loop
	breath = CreateSound(client, path)
	breath:PlayEx(0.6, 100)
	breath:FadeOut(5)
end

local function PickForcedTarget(client)
	local targets = {}

	for _, target in ipairs(player.GetAll()) do
		if target == client or !target:Alive() or target:GetNoDraw()
		or target:GetPos():DistToSqr(client:GetPos()) > FORCED_ATTACK_RANGE * FORCED_ATTACK_RANGE then
			continue
		end

		local trace = util.TraceLine({
			start = client:EyePos(),
			endpos = target:EyePos(),
			filter = client,
			mask = MASK_SHOT
		})

		if trace.Entity == target or !trace.Hit then
			targets[#targets + 1] = target
		end
	end

	return targets[math.random(#targets)]
end

local function Attack(client)
	playInHead("attack")
	attackEnd = CurTime() + ATTACK_LENGTH

	if ix.config.Get("sanityForcedAttack", false) and client:IsWepRaised() then
		forcedTarget = PickForcedTarget(client)
		forcedEnd = CurTime() + FORCED_ATTACK_LENGTH
	end
end

-- everything that can happen at a sanity level or below it
-- from: the pressure it takes, see cl_buildup.lua. They start out rare and get more frequent with it
-- first: seconds until it happens for the first time, delay: seconds between each one after that
local events = {
	{level = 3, from = 0.45, run = Footsteps, first = {1, 7}, delay = {1, 7}, delayStill = {2, 11}},
	{level = 2, from = 0.55, run = Blood, first = {2, 11}, delay = {2, 4}},
	{level = 1, from = 0.7, run = Noise, first = {13, 35}, delay = {10, 20}},
	{level = 1, from = 0.75, run = Ambient, first = {12, 40}, delay = {20, 120}},
	{level = 1, from = 0.8, run = Breath, first = {5, 13}, delay = {10, 18}},
	{level = 1, from = 0.85, run = Attack, first = {40, 120}, delay = {40, 200}}
}

function PLUGIN:Think()
	local client = LocalPlayer()
	if !IsValid(client) then return end

	local level = client:Alive() and client:GetCharacter() and client:GetSanityLevel() or #self.levels

	if level > 1 then
		attackEnd = 0
		forcedTarget = nil
	end

	local pressure = self:GetPressure()
	local rarity = Lerp(pressure, 4, 1)

	for _, event in ipairs(events) do
		if level > event.level or pressure < event.from then
			event.next = nil
		elseif !event.next then
			event.next = CurTime() + math.Rand(event.first[1], event.first[2]) * rarity
		elseif event.next < CurTime() then
			local still = event.delayStill and client:GetVelocity():Length() < 25
			local delay = still and event.delayStill or event.delay

			event.next = CurTime() + math.Rand(delay[1], delay[2]) * rarity
			event.run(client)
		end
	end
end

-- drags the aim toward the target and holds the trigger
function PLUGIN:CreateMove(cmd)
	if forcedEnd < CurTime() or !IsValid(forcedTarget) then return end

	local client = LocalPlayer()
	if !client:Alive() or !forcedTarget:Alive() then return end

	local wanted = (forcedTarget:EyePos() - client:EyePos()):Angle()

	cmd:SetViewAngles(LerpAngle(math.min(FrameTime() * 5, 1), cmd:GetViewAngles(), wanted))
	cmd:AddKey(IN_ATTACK)
end

local vignette = ix.util.GetMaterial("helix/gui/vignette.png")
local intensity = 0

local colorModify = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_mulr"] = 0,
	["$pp_colour_mulg"] = 0,
	["$pp_colour_mulb"] = 0
}

function PLUGIN:RenderScreenspaceEffects()
	local active = attackEnd > CurTime() and ix.option.Get("sanityScreenEffects", true)

	intensity = math.Approach(intensity, active and 1 or 0, FrameTime())
	if intensity <= 0 then return end

	colorModify["$pp_colour_addb"] = 0.1 * intensity
	colorModify["$pp_colour_brightness"] = -0.1 * intensity
	colorModify["$pp_colour_contrast"] = 1 + intensity
	colorModify["$pp_colour_colour"] = 1 - 0.5 * intensity

	DrawColorModify(colorModify)
	DrawMotionBlur(0.2, 0.8 * intensity, 0.01)
end

function PLUGIN:HUDPaintBackground()
	if intensity <= 0 then return end

	surface.SetMaterial(vignette)
	surface.SetDrawColor(0, 0, 0, 255 * intensity)
	surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
end

-- there's no bar for it, so say when it gets worse
function PLUGIN:OnLocalVarSet(key, value)
	if key != "sanity" then return end

	local level = value and LocalPlayer():GetSanityLevel()

	if level and self.lastLevel and level < self.lastLevel and level < 5 then
		chat.AddText(Color(190, 150, 200), L("sanityWorse" .. level))
	end

	self.lastLevel = level
end
