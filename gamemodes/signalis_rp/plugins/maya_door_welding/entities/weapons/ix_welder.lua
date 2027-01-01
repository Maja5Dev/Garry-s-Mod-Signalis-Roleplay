SWEP.PrintName = "Portable Welder"
SWEP.Category = "Signalis Maintenance"
SWEP.Author = "Maya"
SWEP.Purpose = "Welding doors shut and cutting them open again."
SWEP.Instructions = "Hold primary fire on a closed door to weld it shut.\nHold secondary fire to cut through a weld or a lock."

SWEP.Slot = 0
SWEP.SlotPos = 7
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.Drop = false

SWEP.Spawnable = true
SWEP.AdminOnly = true

SWEP.HoldType = "pistol"
SWEP.IsAlwaysRaised = true

-- only the hands are used, the torch is drawn instead of the pistol
SWEP.ViewModel = "models/weapons/c_pistol.mdl"
SWEP.ViewModelFOV = 54
SWEP.UseHands = true
SWEP.WorldModel = "models/signalis_rp/welder_torch.mdl"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = ""

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = ""

local DELAY = 0.1

function SWEP:SetupDataTables()
	self:NetworkVar("Entity", 0, "Target") -- the weld or lock that is worked on
	self:NetworkVar("Float", 0, "WorkUntil")
	self:NetworkVar("Bool", 0, "Cutting")
end

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
end

function SWEP:PrimaryAttack()
	self:Work(false)
end

function SWEP:SecondaryAttack()
	self:Work(true)
end

function SWEP:Work(bCut)
	self:SetNextPrimaryFire(CurTime() + DELAY)
	self:SetNextSecondaryFire(CurTime() + DELAY)

	if (CLIENT) then return end

	local target, position, normal = ix.plugin.Get("maya_door_welding"):UseWelder(self:GetOwner(), self, bCut, DELAY)
	-- it's gone if the welder just broke
	if (!target or !IsValid(self)) then return end

	self:SetTarget(target)
	self:SetCutting(bCut)
	self:SetWorkUntil(CurTime() + DELAY * 3)

	if (!self.sound) then
		self:EmitSound("ambient/energy/weld" .. math.random(1, 2) .. ".wav", 65)

		self.sound = CreateSound(self, "ambient/energy/electric_loop.wav")
		self.sound:SetSoundLevel(65)
		self.sound:PlayEx(0.6, 130)
	end

	local effect = EffectData()
	effect:SetOrigin(position)
	effect:SetNormal(normal)
	effect:SetEntity(self)
	-- the last one sends it to the player who welds too
	util.Effect("ix_weld_sparks", effect, true, true)
end

function SWEP:StopSound()
	if (self.sound) then
		self.sound:Stop()
		self.sound = nil
	end
end

function SWEP:Think()
	if (SERVER and self:GetWorkUntil() < CurTime()) then
		self:StopSound()
	end
end

function SWEP:Holster()
	self:StopSound()
	return true
end

function SWEP:OnRemove()
	self:StopSound()
end

if (SERVER) then return end

local TORCH_MODEL = SWEP.WorldModel
local MACHINE_MODEL = "models/signalis_rp/portable_welder.mdl"
local CABLE = Material("cable/cable2")
local CABLE_COLOR = Color(60, 60, 60)

-- in the right hand, and the end of the cable on the torch
local GRIP_OFFSET = Vector(3.6, 1.4, -0.8)
local CABLE_OFFSET = Vector(-5, 0, 0)

local models = {}

local function DrawModelAt(path, position, angles, flags)
	if (!IsValid(models[path])) then
		models[path] = ClientsideModel(path, RENDERGROUP_OPAQUE)
		if (!IsValid(models[path])) then return end

		models[path]:SetNoDraw(true)
	end

	models[path]:SetRenderOrigin(position)
	models[path]:SetRenderAngles(angles)
	models[path]:SetupBones()
	models[path]:DrawModel(flags)
end

-- Returns where the torch is
local function DrawTorch(entity, flags)
	local bone = entity:LookupBone("ValveBiped.Bip01_R_Hand")
	local matrix = bone and entity:GetBoneMatrix(bone)
	if (!matrix) then return end

	-- the hand bone is upside down
	local position, angles = LocalToWorld(GRIP_OFFSET, Angle(0, 0, 180), matrix:GetTranslation(), matrix:GetAngles())
	DrawModelAt(TORCH_MODEL, position, angles, flags)

	return position, angles
end

function SWEP:PreDrawViewModel()
	render.SetBlend(0)
end

function SWEP:PostDrawViewModel(viewModel, weapon, client, flags)
	render.SetBlend(1)
	DrawTorch(viewModel, flags)
end

-- The machine is on their back, with a cable to the torch
function SWEP:DrawWorldModel(flags)
	local client = self:GetOwner()

	if (!IsValid(client)) then
		self:DrawModel(flags)
		return
	end

	local position, angles = DrawTorch(client, flags)
	local bone = client:LookupBone("ValveBiped.Bip01_Spine2")
	local matrix = bone and client:GetBoneMatrix(bone)
	if (!position or !matrix) then return end

	local body = Angle(0, client:EyeAngles().y, 0)
	local machine = matrix:GetTranslation() - body:Forward() * 11 - body:Right() * 2 - Vector(0, 0, 8)
	DrawModelAt(MACHINE_MODEL, machine, Angle(0, body.y + 90, 0), flags)

	local from = machine + body:Right() * 8 + Vector(0, 0, 3)
	local to = LocalToWorld(CABLE_OFFSET, angle_zero, position, angles)
	local middle = (from + to) / 2 - Vector(0, 0, 8)

	render.SetMaterial(CABLE)
	render.StartBeam(9)

	for i = 0, 8 do
		local fraction = i / 8
		render.AddBeam(LerpVector(fraction, LerpVector(fraction, from, middle), LerpVector(fraction, middle, to)), 0.8, fraction * 4,
			CABLE_COLOR)
	end

	render.EndBeam()
end

function SWEP:DrawHUD()
	local target = self:GetTarget()
	if (!IsValid(target) or !target.GetProgress or self:GetWorkUntil() < CurTime()) then return end

	local width, height = ScreenScale(80), ScreenScale(3)
	local x, y = (ScrW() - width) / 2, ScrH() * 0.6

	draw.SimpleTextOutlined(L(self:GetCutting() and "weldCutting" or "weldProgress"), "ixSmallFont", ScrW() / 2, y - 4, color_white,
		TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, color_black)

	surface.SetDrawColor(0, 0, 0, 180)
	surface.DrawRect(x, y, width, height)
	surface.SetDrawColor(ix.config.Get("color"))
	surface.DrawRect(x + 1, y + 1, (width - 2) * target:GetProgress(), height - 2)
end
