local PLUGIN = PLUGIN

-- What a breaking Persona, bioresonant sickness or low sanity makes people see and hear, on top of the Breach 2 effects.

local RADIO_SOUNDS = {
	"eternalis/signalis_radio/tcp_d1_12_three_note_odditiy_irdial.mp3",
	"eternalis/signalis_radio/tcp_d1_01_the_swedish_rhapsody_irdial.mp3"
}
local STATIC_SOUND = "eternalis/signalis_radio/tcp_random_radio_static.mp3"

local RADIO_TIME = 7
local FACE_TIME = 3
local FACE_RANGE = 800

local redScreen -- {start, finish, text}
local textFlash -- {finish, text, x, y}
local bigText -- {start, length, lines}
local falseFace -- {target, model, finish}
local radio, radioEnd
local resonanceSound

-- persona degradation and sickness stay when the sanity system gets disabled, but they don't do anything then
local function getLevel(name)
	if !LocalPlayer():GetSanity() then return 0 end
	if !KAHS_IsStatusAllowed or !ix.config.Get("AdvancedHealingSystemEnabled", true) then return 0 end

	for _, status in ipairs(LocalHealthStatuses or {}) do
		if status.name == name then
			return status.level or 0
		end
	end

	return 0
end

-- from statuses that make people see things, like mushrooms
local function getStatusHallucinations()
	if !SH_KAHS_HEALTH_STATUSES or !ix.config.Get("AdvancedHealingSystemEnabled", true) then return 0 end

	local level = 0

	for _, v in ipairs(LocalHealthStatuses or {}) do
		local status = SH_KAHS_HEALTH_STATUSES[v.name]

		if status and status.hallucinates and !v.dormant then
			level = math.max(level, status.hallucinates)
		end
	end

	return level
end

-- 0 is a clear mind, 3 is the worst
function PLUGIN:GetHallucinationLevel()
	local client = LocalPlayer()
	if !client:Alive() or !client:GetCharacter() then return 0 end

	local sanity = client:GetSanityLevel()
	local worst = math.max(getLevel(self.PERSONA), getLevel(self.SICKNESS))
	local level = math.max(sanity == 1 and 2 or sanity == 2 and 1 or 0, getStatusHallucinations())

	if worst >= 75 then
		return math.max(level, 2) + (level == 2 and 1 or 0)
	elseif worst >= 50 then
		return math.max(level, 1)
	end

	return level
end

local function randomLine()
	return PLUGIN:GetMemoryLine()
end

local function RedScreen()
	if !ix.option.Get("sanityScreenEffects", true) then return end

	-- gone before you can be sure what it said, or slow for people who don't want flashes
	local length = ix.option.Get("sanityFlashes", true) and math.Rand(0.15, 0.25) or 1.5

	redScreen = {start = CurTime(), finish = CurTime() + length, text = randomLine()}
	surface.PlaySound("lowhp/hbeat.wav")
end

-- for when something shows up, see cl_peripheral.lua. The world stays visible behind it
function PLUGIN:ShowBigText()
	if !ix.option.Get("sanityScreenEffects", true) then return end

	if ix.option.Get("sanityFlashes", true) then
		bigText = {start = CurTime(), length = 0.7, lines = {randomLine(), randomLine()}}
	else
		bigText = {start = CurTime(), length = 1.5, lines = {randomLine()}, bCalm = true}
	end
end

local function TextFlash()
	if !ix.option.Get("sanityScreenEffects", true) then return end

	-- off to the side, so you're never sure that you read it
	textFlash = {
		finish = CurTime() + math.Rand(0.25, 0.6),
		text = randomLine(),
		x = math.Rand(0.15, 0.85),
		y = math.Rand(0.15, 0.85)
	}
end

local function stopRadio()
	if radio then
		radio:Stop()
		radio, radioEnd = nil, nil
	end
end

local function RadioVoice(client)
	local path = RADIO_SOUNDS[math.random(#RADIO_SOUNDS)]
	if radio or PLUGIN:IsTransmitting() or !file.Exists("sound/" .. path, "GAME") then return end

	radio = CreateSound(client, path)
	radio:PlayEx(0.25, math.random(80, 100))
	radio:ChangeVolume(0, RADIO_TIME)
	radioEnd = CurTime() + RADIO_TIME
end

local function endFalseFace()
	if falseFace and IsValid(falseFace.model) then
		falseFace.model:Remove()
	end

	falseFace = nil
end

-- someone you can see is wearing your face, or one from a stranger
local function FalseFace(client)
	if falseFace then return end

	local people, models = {}, {}

	for _, other in ipairs(player.GetAll()) do
		if other:Alive() and !other:GetNoDraw() and !other:IsDormant() then
			if other != client and other:GetPos():DistToSqr(client:GetPos()) < FACE_RANGE * FACE_RANGE
			and other:GetModel() != client:GetModel() then
				table.insert(people, other)
			end

			table.insert(models, other)
		end
	end

	local target = people[math.random(#people)]
	if !target then return end

	-- mostly your own
	local source = math.random(1, 3) != 1 and client or models[math.random(#models)]
	if source:GetModel() == target:GetModel() then source = client end

	local model = ClientsideModel(source:GetModel(), RENDERGROUP_OPAQUE)
	if !IsValid(model) then return end

	model:SetSkin(source:GetSkin())

	for _, group in ipairs(source:GetBodyGroups()) do
		model:SetBodygroup(group.id, source:GetBodygroup(group.id))
	end

	model:SetPos(target:GetPos())
	model:SetParent(target)
	model:AddEffects(EF_BONEMERGE)

	falseFace = {target = target, model = model, finish = CurTime() + FACE_TIME}
end

-- hides the real one while the other stands in for them
function PLUGIN:PrePlayerDraw(client)
	if falseFace and falseFace.target == client and IsValid(falseFace.model) then
		return true
	end
end

-- level: from which hallucination level it happens, delay: seconds between two, halved at the worst level
local events = {
	{level = 1, run = TextFlash, delay = {40, 120}},
	{level = 1, run = RadioVoice, delay = {60, 180}},
	{level = 2, run = RedScreen, delay = {60, 160}},
	{level = 2, run = FalseFace, delay = {50, 150}}
}

-- hears and sees the static of strong bioresonance before getting sick from it
local function updateResonance(client)
	local strength = client:Alive() and client:GetLocalVar("resonance", 0) or 0
	local sickness = getLevel(PLUGIN.SICKNESS)
	local volume = math.Clamp(strength * 0.04 + sickness * 0.002, 0, 0.35)

	if volume < 0.02 then
		if resonanceSound then
			resonanceSound:Stop()
			resonanceSound = nil
		end

		return
	end

	if !resonanceSound and file.Exists("sound/" .. STATIC_SOUND, "GAME") then
		resonanceSound = CreateSound(client, STATIC_SOUND)
		resonanceSound:PlayEx(0, 90)
	elseif resonanceSound and !resonanceSound:IsPlaying() then
		-- the recording ran out
		resonanceSound = nil
	end

	if resonanceSound then
		resonanceSound:ChangeVolume(volume, 1)
	end
end

local nextUpdate = 0

timer.Create("ixHallucinations", 0.1, 0, function()
	local client = LocalPlayer()
	if !IsValid(client) or !client.GetCharacter then return end

	if radioEnd and radioEnd < CurTime() then
		stopRadio()
	end

	if falseFace and (falseFace.finish < CurTime() or !IsValid(falseFace.target) or !falseFace.target:Alive()) then
		endFalseFace()
	end

	if nextUpdate < CurTime() then
		nextUpdate = CurTime() + 1
		updateResonance(client)
	end

	local level = PLUGIN:GetHallucinationLevel()

	for _, event in ipairs(events) do
		if level < event.level then
			event.next = nil
		elseif !event.next or event.next < CurTime() then
			local bFirst = !event.next
			event.next = CurTime() + math.Rand(event.delay[1], event.delay[2]) * (level == 3 and 0.5 or 1)

			if !bFirst then
				event.run(client)
			end
		end
	end
end)

function PLUGIN:HUDPaint()
	local client = LocalPlayer()
	if !client:Alive() then return end

	local w, h = ScrW(), ScrH()

	if ix.option.Get("sanityScreenEffects", true) then
		local strength = client:GetLocalVar("resonance", 0) * 6 + getLevel(self.SICKNESS) * 0.5

		if strength >= 1 then
			self:DrawStatic(math.min(strength, 90), 35)
		end
	end

	if redScreen then
		if redScreen.finish < CurTime() then
			redScreen = nil
		else
			-- eases in and out
			local fraction = math.TimeFraction(redScreen.start, redScreen.finish, CurTime())
			local alpha = math.sin(fraction * math.pi)

			surface.SetDrawColor(130, 0, 0, 200 * alpha)
			surface.DrawRect(0, 0, w, h)
			self:DrawMemoryText(redScreen.text, Color(0, 0, 0, 255 * alpha))
		end
	end

	if bigText then
		local fraction = (CurTime() - bigText.start) / bigText.length

		if fraction >= 1 then
			bigText = nil
		else
			local text = bigText.lines[math.floor(fraction * #bigText.lines) + 1]

			self:DrawMemoryText(text, Color(200, 30, 30, bigText.bCalm and math.sin(fraction * math.pi) * 200 or 230))
		end
	end

	if textFlash then
		if textFlash.finish < CurTime() then
			textFlash = nil
		else
			draw.SimpleText(textFlash.text, "HealthStatusView1", w * textFlash.x, h * textFlash.y, Color(200, 30, 30, 200),
				TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end

-- Persona messages, sent when it gets worse and by /Persona

local stageColor = Color(237, 50, 28)

net.Receive("ixPersonaInfo", function()
	local stage = net.ReadUInt(3)
	local habit = net.ReadString()
	local bFetish = net.ReadBool()
	local bHasFetish = net.ReadBool()
	local habits = net.ReadTable()

	for i, name in ipairs(habits) do
		habits[i] = L("personaHabit_" .. name)
	end

	if stage > 0 then
		chat.AddText(stageColor, L("personaStage" .. stage))
	elseif habit != "" then
		chat.AddText(color_white, L("personaSteady", L("personaHabit_" .. habit)))
	else
		chat.AddText(color_white, L(bFetish and "personaFetishOnly" or "personaUnsteady"))
	end

	chat.AddText(Color(190, 150, 200), L("personaHelps", table.concat(habits, ", ")))

	if bHasFetish and !bFetish then
		chat.AddText(Color(190, 150, 200), L("personaNoFetish"))
	end
end)
