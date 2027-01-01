local PLUGIN = PLUGIN

local LOOK_TIME = 1.2 -- how long someone has to be looked at before they are met
local SHOW_TIME, READ_TIME = 5, 9
local LINE_TIME = 0.14 -- the lines of the file appear one after another
local FADE_TIME = 0.3
local MAX_WAITING = 3

local RED = Color(232, 12, 20)
local NAME = Color(240, 232, 230)
local GRAY = Color(58, 56, 56)

local OPEN_SOUND = "eternalis/ui/bleep_high.wav"
local LINE_SOUND = "eternalis/ui/beep_mid.wav"
local MISSING_SOUND = "eternalis/ui/denied_01.wav"

ix.option.Add("profileCardsEnabled", ix.type.bool, true, {
	category = "Profile Cards"
})

PLUGIN.waiting = PLUGIN.waiting or {}

-- Everything is as big as in the game, compared to the height of the screen
local function Scale(size)
	return math.Round(size * ScrH() / 720 * 0.62)
end

function PLUGIN:LoadFonts(font, genericFont)
	surface.CreateFont("ixProfileName", {font = font, size = Scale(66), extended = true, weight = 400})
	surface.CreateFont("ixProfileLine", {font = font, size = Scale(44), extended = true, weight = 400})
	surface.CreateFont("ixProfileStamp", {font = "Lucida Console", size = Scale(34), extended = true, weight = 400})
	surface.CreateFont("ixProfileTiny", {font = "Lucida Console", size = Scale(15), extended = true, antialias = false, weight = 800})
end

local PANEL = {}

function PANEL:Init()
	ix.gui.profileCard = self

	self:SetSize(ScrW(), Scale(460))
	self:SetPos(0, ScrH() * 0.07)
	self:SetAlpha(0)
	self:AlphaTo(255, 0.1)

	-- it's only looked at, everything can still be used
	self:SetMouseInputEnabled(false)
	self:SetKeyboardInputEnabled(false)
	self:SetDrawOnTop(true)

	self.start = RealTime()
	self.shown = 0
end

function PANEL:SetFile(file, time)
	self.file = file
	self.finish = self.start + time
	self.lines = {}

	if (!file.bMissing) then
		self.lines = {L("profileNumber", file.number), L("profileType", file.type)}
		self.lines[#self.lines + 1] = file.department
		self.lines[#self.lines + 1] = file.job
	end

	self.stamp = "[ " .. L(file.bMissing and "profileMissing" or "profileGranted") .. " ]"

	-- long names and jobs can't go off the screen
	self.nameX = self:GetWide() / 2 - Scale(98)

	local space = self:GetWide() - Scale(300) -- without the picture and the borders
	local width = Scale(220)

	self.nameFont = "ixProfileName"
	surface.SetFont(self.nameFont)

	if (surface.GetTextSize(file.name) > space) then
		self.nameFont = "ixProfileLine"
		surface.SetFont(self.nameFont)
	end

	width = math.max(width, (surface.GetTextSize(file.name)))
	surface.SetFont("ixProfileLine")

	for _, line in ipairs(self.lines) do
		width = math.max(width, (surface.GetTextSize(line)))
	end

	self.nameX = math.min(self.nameX, self:GetWide() - math.min(width, space) - Scale(40))
	self.pictureX = self.nameX - Scale(220)

	if (!file.bMissing) then
		self:CreatePicture(file)
	end

	surface.PlaySound(file.bMissing and MISSING_SOUND or OPEN_SOUND)
end

-- A photo of the face, whatever they look like
function PANEL:CreatePicture(file)
	local picture = self:Add("DModelPanel")
	picture:SetPos(self.pictureX + 2, Scale(50) + 2)
	picture:SetSize(Scale(184) - 4, Scale(256) - 4)
	picture:SetMouseInputEnabled(false)
	picture:SetModel(hook.Run("GetShownModel", file.model) or file.model)
	picture:SetFOV(26)
	picture:SetAmbientLight(Color(90, 88, 88))
	picture:SetDirectionalLight(BOX_TOP, Color(120, 115, 112))
	picture:SetDirectionalLight(BOX_FRONT, Color(165, 160, 156))

	local entity = picture:GetEntity()
	if (!IsValid(entity)) then return end

	entity:SetSkin(file.skin)

	for index, value in pairs(file.groups or {}) do
		if (tonumber(index)) then
			entity:SetBodygroup(tonumber(index), tonumber(value) or 0)
		end
	end

	-- a photo doesn't move
	picture.LayoutEntity = function() end
	entity:SetAngles(angle_zero)

	local sequence = entity:LookupSequence("idle_unarmed")

	if (sequence <= 0) then
		sequence = entity:SelectWeightedSequence(ACT_IDLE)
	end

	entity:ResetSequence(math.max(sequence, 0))
	entity:SetupBones()

	local bone = entity:LookupBone("ValveBiped.Bip01_Head1")
	local head = bone and entity:GetBonePosition(bone) or Vector(0, 0, entity:OBBMaxs().z - 8)

	picture:SetLookAt(head + Vector(0, 0, 2))
	picture:SetCamPos(head + Vector(38, 0, 2))

	self.picture = picture
end

function PANEL:Think()
	local time = RealTime()

	if (self.bClosing) then return end

	if (time > self.finish) then
		self:Close()
		return
	end

	local shown = math.min(math.floor((time - self.start) / LINE_TIME), #self.lines)

	if (shown > self.shown) then
		self.shown = shown
		surface.PlaySound(LINE_SOUND)
	end
end

function PANEL:Close()
	self.bClosing = true
	self:AlphaTo(0, FADE_TIME, 0, function()
		self:Remove()
		PLUGIN:ShowNext()
	end)
end

function PANEL:Paint(width, height)
	surface.SetDrawColor(13, 11, 11, 242)
	surface.DrawRect(0, 0, width, height)

	if (!self.file) then return end

	local file = self.file
	local x, y, w, h = self.pictureX, Scale(50), Scale(184), Scale(256)

	surface.SetDrawColor(GRAY)
	surface.DrawRect(x, y, w, h)

	if (file.bMissing) then
		draw.SimpleText(L("profileNoPicture"), "ixProfileTiny", x + w / 2, y + h / 2, RED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	draw.SimpleText(file.name, self.nameFont, self.nameX, y - Scale(8), NAME)

	for i = 1, self.shown do
		draw.SimpleText(self.lines[i], "ixProfileLine", self.nameX, y + Scale(62 + (i - 1) * 51), RED)
	end

	-- the stamp is thin at first and gets its frame last
	local time = RealTime() - self.start - LINE_TIME * 2
	if (time < 0) then return end

	local stampW, stampH = Scale(504), Scale(56)
	local stampX, stampY = self.pictureX + Scale(66), Scale(334)

	if (time < LINE_TIME) then
		surface.SetDrawColor(RED)
		surface.DrawRect(stampX + Scale(16), stampY + stampH / 2, stampW - Scale(32), 2)
		return
	end

	draw.SimpleText(self.stamp, "ixProfileStamp", stampX + stampW / 2, stampY + stampH / 2, RED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	if (time > LINE_TIME * 3) then
		surface.SetDrawColor(RED)
		surface.DrawOutlinedRect(stampX, stampY, stampW, stampH, 2)
	end
end

-- The frame is above the photo
function PANEL:PaintOver(width, height)
	if (!self.file) then return end

	local file = self.file
	local x, y, w, h = self.pictureX, Scale(50), Scale(184), Scale(256)
	local corner = Scale(22)

	surface.SetDrawColor(RED)
	surface.DrawOutlinedRect(x, y, w, h, 2)

	draw.NoTexture()
	surface.DrawPoly({
		{x = x + w - corner, y = y},
		{x = x + w, y = y},
		{x = x + w, y = y + corner}
	})

	if (!file.bMissing) then
		draw.SimpleText(L(file.bReplika and "profileReplika" or "profileGestalt"), "ixProfileTiny", x + w - 5, y + h - 4, NAME,
			TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
	end

	Schema.ui.DrawScanlines(0, 0, width, height, 45)
end

vgui.Register("ixProfileCard", PANEL, "EditablePanel")

function PLUGIN:ShowNext()
	local info = table.remove(self.waiting, 1)
	if (!info) then return end

	vgui.Create("ixProfileCard"):SetFile(info.file, info.time)
end

net.Receive("ixProfileCard", function()
	local bMeeting = net.ReadBool()
	local file = net.ReadTable()

	if (bMeeting and !ix.option.Get("profileCardsEnabled", true)) then return end

	local info = {file = file, time = bMeeting and SHOW_TIME or READ_TIME}

	if (bMeeting) then
		if (#PLUGIN.waiting >= MAX_WAITING) then return end

		PLUGIN.waiting[#PLUGIN.waiting + 1] = info

		if (!IsValid(ix.gui.profileCard)) then
			PLUGIN:ShowNext()
		end

		return
	end

	-- someone who reads a card wants to see it now
	if (IsValid(ix.gui.profileCard)) then
		ix.gui.profileCard:Remove()
	end

	table.insert(PLUGIN.waiting, 1, info)
	PLUGIN:ShowNext()
end)

local lookedAt, lookStart
local asked = {}

function PLUGIN:CharacterLoaded()
	asked = {}
end

-- Meeting someone who doesn't have to say who they are
timer.Create("ixProfileMeet", 0.2, 0, function()
	local client = LocalPlayer()

	if (!IsValid(client) or !client:GetCharacter() or !client:Alive() or client:IsWepRaised() or
		!ix.config.Get("profileCardsEnabled", true) or !ix.option.Get("profileCardsEnabled", true)) then
		lookedAt = nil
		return
	end

	local target = client:GetEyeTrace().Entity
	local character = IsValid(target) and target:IsPlayer() and !target:GetNoDraw() and target:GetCharacter()

	if (!character or asked[character:GetID()] or
		target:GetPos():DistToSqr(client:GetPos()) > PLUGIN.meetDistance * PLUGIN.meetDistance) then
		lookedAt = nil
		return
	end

	if (lookedAt != target) then
		lookedAt, lookStart = target, CurTime()
		return
	end

	if (CurTime() - lookStart < LOOK_TIME or !client:GetCharacter():DoesRecognize(character)) then return end

	asked[character:GetID()] = true

	net.Start("ixProfileMeet")
		net.WriteEntity(target)
	net.SendToServer()
end)
