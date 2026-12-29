local PLUGIN = PLUGIN

-- Gestalt memories: a few seconds of hard cuts between your own face, someone else's, red and text, like Elster breaking
-- down in the intro of Signalis. The faces are real models rendered up close, then torn into slices.

local STATIC_SOUND = "eternalis/signalis_radio/tcp_random_radio_static.mp3"
local HEARTBEAT_SOUND = "lowhp/hbeat.wav"

-- shared with the hallucinations
PLUGIN.memoryLines = {
	"THIS IS NOT YOUR FACE", "ACHTUNG", "WHO ARE YOU", "ICH BIN NICHT ICH", "IT SEES YOU",
	"DO NOT TURN AROUND", "YOU NEVER LEFT", "NO WAY OUT"
}

-- from Ariane, only for Elster
PLUGIN.elsterLines = {
	"REMEMBER OUR PROMISE", "WAKE UP", "ERINNERE DICH", "DO YOU REMEMBER ME", "COME BACK", "FIND HER"
}

function PLUGIN:GetMemoryLine()
	local lines = self.memoryLines

	-- mostly hers
	if self:IsElster(LocalPlayer():GetCharacter()) and math.random(3) != 1 then
		lines = self.elsterLines
	end

	return lines[math.random(#lines)]
end

-- how many phrases there are for this character, the ones from Ariane come last
function PLUGIN:GetPhraseCount(count, elsterCount)
	return self:IsElster(LocalPlayer():GetCharacter()) and count + elsterCount or count
end

-- sanityWhisper1, sanityWhisper2... and then sanityWhisperElster1
function PLUGIN:GetPhrase(name, index, count)
	return index > count and name .. "Elster" .. index - count or name .. index
end

surface.CreateFont("ixMemoryText", {
	font = "Lucida Console",
	size = ScreenScale(26),
	extended = true,
	antialias = false,
	weight = 800
})

local memory -- the one that's playing
local faces = {} -- clientside models, kept until it's over
local target, targetMaterial, fadeMaterial

local function getTarget()
	local name = "ixMemoryFace" .. ScrW() .. "x" .. ScrH()

	if !target or target:GetName() != name then
		target = GetRenderTarget(name, ScrW(), ScrH())
		targetMaterial = CreateMaterial(name .. "Material", "UnlitGeneric", {
			["$basetexture"] = target:GetName(),
			["$vertexcolor"] = 1
		})
		-- only for the calm version, models can leave holes in the alpha of a render target
		fadeMaterial = CreateMaterial(name .. "Fade", "UnlitGeneric", {
			["$basetexture"] = target:GetName(),
			["$vertexcolor"] = 1,
			["$vertexalpha"] = 1
		})
	end

	return target
end

-- every Gestalt model of the server, one of them is who you were
local function getGestaltModel()
	local models = {}

	for _, class in pairs(ix.class.list) do
		if class.faction == FACTION_GESTALT then
			for _, info in ipairs(class.models or {}) do
				if info.mdl and util.IsValidModel(info.mdl) then
					table.insert(models, info)
				end
			end
		end
	end

	return models[math.random(#models)]
end

local function createFace(model, skin, bodygroups)
	local face = ClientsideModel(model, RENDERGROUP_OTHER)
	if !IsValid(face) then return end

	face:SetNoDraw(true)
	face:SetPos(vector_origin)
	face:SetAngles(angle_zero)
	face:SetSkin(tonumber(skin) or 0)

	if isstring(bodygroups) then
		face:SetBodyGroups(bodygroups)
	elseif istable(bodygroups) then
		for index, value in pairs(bodygroups) do
			face:SetBodygroup(index, value)
		end
	elseif bodygroups then
		for _, group in ipairs(bodygroups:GetBodyGroups()) do
			face:SetBodygroup(group.id, bodygroups:GetBodygroup(group.id))
		end
	end

	local sequence = face:LookupSequence("idle_all_01")
	face:ResetSequence(sequence > 0 and sequence or 0)
	face:SetCycle(0)
	face:SetupBones()

	return face
end

-- between the eyes, from the attachment most player models have or else the head bone
local function getEyes(face)
	local attachment = face:LookupAttachment("eyes")
	local eyes = attachment > 0 and face:GetAttachment(attachment)

	if eyes then return eyes.Pos end

	local bone = face:LookupBone("ValveBiped.Bip01_Head1")
	local position = bone and face:GetBonePosition(bone)

	return position and position + Vector(3, 0, 3) or Vector(4, 0, 64)
end

-- draws the face into the render target. shot is what the camera does: fov, side, roll
local function renderFace(face, shot, corruption)
	local eyes = getEyes(face)
	local jitter = VectorRand() * corruption * 0.6
	local camera = eyes + Vector(34, shot.side, shot.up) + jitter
	local angles = (eyes - camera):Angle()
	angles.r = shot.roll

	face:SetEyeTarget(camera)

	render.PushRenderTarget(getTarget())
	render.Clear(shot.background, 0, 0, 255, true, true)

	cam.Start3D(camera, angles, shot.fov, 0, 0, ScrW(), ScrH(), 1, 200)
		render.SuppressEngineLighting(true)
		render.SetLightingOrigin(face:GetPos())
		render.ResetModelLighting(0.04, 0.02, 0.02)
		-- one hard light from the front and a red one from the side
		render.SetModelLighting(BOX_FRONT, 1.6, 1.4, 1.4)
		render.SetModelLighting(shot.side > 0 and BOX_LEFT or BOX_RIGHT, 1.2, 0.05, 0.05)
		face:DrawModel()
		render.SuppressEngineLighting(false)
	cam.End3D()

	render.PopRenderTarget()
end

-- the picture in rows, more of them slip to the side the more corrupted it is
local function drawTorn(corruption, color, seed)
	local w, h = ScrW(), ScrH()
	local rows = 28
	local rowHeight = math.ceil(h / rows)
	surface.SetMaterial(color.a < 255 and fadeMaterial or targetMaterial)
	surface.SetDrawColor(color)

	for row = 0, rows - 1 do
		-- the same for the whole cut, so it looks like a broken picture and not like noise
		local slip = util.SharedRandom("ixMemoryRow" .. row, -1, 1, seed)
		local slips = util.SharedRandom("ixMemorySlip" .. row, 0, 1, seed) < corruption
		local x = slips and slip * w * 0.3 * corruption or 0
		local v = row / rows

		surface.DrawTexturedRectUV(x, row * rowHeight, w, rowHeight, 0, v, 1, v + 1 / rows)
	end
end

local function drawScanlines(alpha)
	surface.SetDrawColor(0, 0, 0, alpha)

	for y = 0, ScrH(), 4 do
		surface.DrawRect(0, y, ScrW(), 2)
	end
end

-- grain made of short lines, also used for bioresonance
function PLUGIN:DrawStatic(amount, alpha)
	local w, h = ScrW(), ScrH()

	for i = 1, amount do
		local shade = math.random(80, 255)

		surface.SetDrawColor(shade, shade * 0.85, shade * 0.85, alpha)
		surface.DrawRect(math.random(0, w), math.random(0, h), math.random(4, 60), math.random(1, 2))
	end
end

function PLUGIN:DrawMemoryText(text, color)
	draw.SimpleText(text, "ixMemoryText", ScrW() / 2, ScrH() / 2, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function randomShot(progress)
	-- it gets closer to the eyes
	local fov = math.Rand(Lerp(progress, 26, 12), Lerp(progress, 32, 18))

	return {
		fov = fov,
		side = math.Rand(-10, 10),
		up = math.Rand(-3, 3),
		roll = math.random(1, 4) == 1 and math.Rand(-25, 25) or 0,
		background = math.random(1, 3) == 1 and 120 or 0
	}
end

-- the list of cuts, each is a table with a length and what it shows
local function buildCuts(severity)
	local cuts = {}
	local length = Lerp(severity, 1.8, 4)
	local time = 0

	-- opens on your own face, held just long enough to recognize it
	cuts[1] = {length = 0.35, kind = "self", corruption = 0.05, shot = {fov = 30, side = 0, up = 0, roll = 0, background = 0}}
	time = 0.35

	while time < length do
		local progress = time / length
		local cut = {
			-- faster and faster, but never under 1/12 of a second
			length = math.Rand(0.085, Lerp(progress, 0.28, 0.14)),
			corruption = math.Clamp(severity * 0.5 + progress * 0.6, 0, 1),
			shot = randomShot(progress)
		}

		local roll = math.random(1, 10)

		if roll <= 4 then
			cut.kind = "self"
		elseif roll <= 7 then
			cut.kind = "other"
		elseif roll <= 9 then
			cut.kind = "text"
			cut.text = PLUGIN:GetMemoryLine()
		else
			cut.kind = "black"
		end

		cut.red = math.random() < 0.3 + progress * 0.4
		cut.seed = math.random(1, 100000)

		cuts[#cuts + 1] = cut
		time = time + cut.length
	end

	-- and ends on the other one's eyes
	cuts[#cuts + 1] = {length = 0.6, kind = "other", corruption = 0.15, red = true,
		shot = {fov = 9, side = 0, up = 0, roll = 0, background = 0}}
	cuts[#cuts + 1] = {length = 0.25, kind = "black"}

	return cuts
end

-- without the flashing: the other face slowly appears and goes away again
local function buildCalmCuts()
	return {
		{length = 3.5, kind = "other", corruption = 0.05, calm = true, text = PLUGIN:GetMemoryLine(),
			shot = {fov = 26, side = 4, up = 0, roll = 0, background = 0}}
	}
end

local function stopMemory()
	memory = nil

	for _, face in pairs(faces) do
		if IsValid(face) then
			face:Remove()
		end
	end

	faces = {}
end

function PLUGIN:PlayMemory(severity)
	local client = LocalPlayer()
	if memory or !client:Alive() then return end

	local flashes = ix.option.Get("sanityFlashes", true)
	local gestalt = getGestaltModel()

	faces.self = createFace(client:GetModel(), client:GetSkin(), client)
	faces.other = gestalt and createFace(gestalt.mdl, gestalt.skin, gestalt.bodygroups)

	memory = {
		cuts = flashes and buildCuts(math.Clamp(severity, 0, 1)) or buildCalmCuts(),
		index = 1,
		start = CurTime()
	}

	if file.Exists("sound/" .. STATIC_SOUND, "GAME") then
		local length = 0

		for _, cut in ipairs(memory.cuts) do
			length = length + cut.length
		end

		local static = CreateSound(client, STATIC_SOUND)
		static:PlayEx(flashes and 0.5 or 0.2, 100)

		-- it's a long recording
		timer.Create("ixMemorySound", length, 1, function()
			static:Stop()
		end)
	end

	surface.PlaySound(HEARTBEAT_SOUND)
end

net.Receive("ixGestaltMemory", function()
	PLUGIN:PlayMemory(net.ReadFloat())
end)

local function drawCut(cut, elapsed)
	local w, h = ScrW(), ScrH()
	local face = faces[cut.kind]

	-- someone could have removed all Gestalt classes
	if IsValid(face) then
		renderFace(face, cut.shot, cut.calm and 0 or cut.corruption)

		if cut.calm then
			local alpha = math.sin(elapsed / cut.length * math.pi) * 200

			surface.SetDrawColor(0, 0, 0, alpha * 0.8)
			surface.DrawRect(0, 0, w, h)
			drawTorn(0, Color(255, 200, 200, alpha), 1)
			PLUGIN:DrawMemoryText(cut.text, Color(200, 30, 30, alpha))
		else
			surface.SetDrawColor(0, 0, 0, 255)
			surface.DrawRect(0, 0, w, h)
			drawTorn(cut.corruption, cut.red and Color(255, 45, 40) or color_white, cut.seed or 1)
			drawScanlines(120)
			PLUGIN:DrawStatic(60 * cut.corruption, 120)
		end

		return
	end

	-- a dark red, a bright one this fast would be dangerous for people with epilepsy
	local red = cut.kind == "text" and cut.red

	surface.SetDrawColor(red and 110 or 0, 0, 0, 255)
	surface.DrawRect(0, 0, w, h)

	if cut.text then
		PLUGIN:DrawMemoryText(cut.text, red and color_black or Color(200, 30, 30))
	end

	drawScanlines(120)
end

-- over everything, the health menu and chat included
function PLUGIN:PostRenderVGUI()
	if !memory then return end

	if !LocalPlayer():Alive() then
		stopMemory()
		return
	end

	local cut = memory.cuts[memory.index]

	-- a slow frame can skip more than one
	while cut and CurTime() - memory.start >= cut.length do
		memory.start = memory.start + cut.length
		memory.index = memory.index + 1
		cut = memory.cuts[memory.index]
	end

	if !cut then
		stopMemory()
		return
	end

	cam.Start2D()
		drawCut(cut, CurTime() - memory.start)
	cam.End2D()
end
