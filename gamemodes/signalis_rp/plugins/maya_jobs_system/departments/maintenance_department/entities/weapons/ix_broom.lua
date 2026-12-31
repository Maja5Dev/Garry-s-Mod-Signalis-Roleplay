
SWEP.PrintName = "Broom"
SWEP.Category = "Signalis Maintenance"
SWEP.Author = "Maya"
SWEP.Purpose = "Sweeping up dirt."
SWEP.Instructions = "Hold primary fire while aiming at dirt on the floor."

SWEP.Slot = 0
SWEP.SlotPos = 6
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.Drop = false

SWEP.Spawnable = true
SWEP.AdminOnly = true

SWEP.HoldType = "shotgun" -- both hands in front
SWEP.IsAlwaysRaised = true

SWEP.ViewModel = "models/weapons/c_arms.mdl"
SWEP.WorldModel = "models/signalis_rp/push_broom.mdl"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = ""
SWEP.Primary.Delay = 0.9

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = ""

local BROOM_MODEL = SWEP.WorldModel
local REACH = 128
local SWEEP_SOUND = "player/footsteps/dirt%d.wav"

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)

	if (CLIENT) then return end

	local client = self:GetOwner()
	local trace = util.TraceLine({
		start = client:GetShootPos(),
		endpos = client:GetShootPos() + client:GetAimVector() * REACH,
		filter = client
	})

	if (!trace.HitWorld or trace.HitNormal.z < 0.7) then return end

	client:EmitSound(string.format(SWEEP_SOUND, math.random(1, 4)), 60, math.random(120, 140))

	if (ix.plugin.Get("maintenance_department"):SweepDirt(trace.HitPos)) then
		local effect = EffectData()
		effect:SetOrigin(trace.HitPos)
		effect:SetNormal(trace.HitNormal)
		effect:SetScale(24)
		util.Effect("WheelDust", effect)
	end
end

function SWEP:SecondaryAttack()
end

if (SERVER) then return end

-- The broom isn't attached to the hands like a normal weapon. It's drawn between the right hand and a point on the floor,
-- so it always stands on its bristles, whatever model or animation the player has.

local AXES = {"x", "y", "z"}

-- Finds out which way the model lies: its long axis, which end has the bristles, and how it has to be turned.
local function GetShape(model)
	local vertices = {}
	local mins, maxs = Vector(math.huge, math.huge, math.huge), Vector(-math.huge, -math.huge, -math.huge)

	for _, info in ipairs(util.GetModelMeshes(model) or {}) do
		for _, vertex in ipairs(info.triangles) do
			vertices[#vertices + 1] = vertex.pos

			for _, axis in ipairs(AXES) do
				mins[axis] = math.min(mins[axis], vertex.pos[axis])
				maxs[axis] = math.max(maxs[axis], vertex.pos[axis])
			end
		end
	end

	if (#vertices == 0) then return end

	local size = maxs - mins
	local long = "x"

	for _, axis in ipairs(AXES) do
		if (size[axis] > size[long]) then
			long = axis
		end
	end

	-- How wide each end is, along the other two axes. The bristles are at the wider one.
	local function GetWidth(bTop)
		local low, high = {}, {}

		for _, position in ipairs(vertices) do
			local fraction = (position[long] - mins[long]) / size[long]

			if ((bTop and fraction > 0.85) or (!bTop and fraction < 0.15)) then
				for _, axis in ipairs(AXES) do
					low[axis] = math.min(low[axis] or math.huge, position[axis])
					high[axis] = math.max(high[axis] or -math.huge, position[axis])
				end
			end
		end

		local widest, width = nil, -1

		for _, axis in ipairs(AXES) do
			if (axis != long and low[axis] and high[axis] - low[axis] > width) then
				widest, width = axis, high[axis] - low[axis]
			end
		end

		return width, widest
	end

	local topWidth, topAxis = GetWidth(true)
	local bottomWidth, bottomAxis = GetWidth(false)
	local bTop = topWidth > bottomWidth
	local head = (mins + maxs) / 2
	head[long] = bTop and maxs[long] or mins[long]

	-- After pointing the long axis somewhere this one goes left and right, which is where the bristles should go
	local sideways = {x = "y", y = "x", z = "y"}

	return {
		long = long,
		direction = bTop and 1 or -1,
		head = head,
		bTurn = (bTop and topAxis or bottomAxis) != sideways[long]
	}
end

local shape
local broom

local function DrawBroom(grip, floor)
	if (!shape) then
		shape = GetShape(BROOM_MODEL) or {long = "z", direction = -1, head = Vector(), bTurn = false}
	end

	if (!IsValid(broom)) then
		broom = ClientsideModel(BROOM_MODEL, RENDERGROUP_OPAQUE)

		if (!IsValid(broom)) then return end

		broom:SetNoDraw(true)
	end

	local direction = (floor - grip):GetNormalized() * shape.direction
	local angles = direction:Angle()

	if (shape.long == "z") then
		angles.p = angles.p + 90
	elseif (shape.long == "y") then
		angles:RotateAroundAxis(angles:Up(), -90)
	end

	if (shape.bTurn) then
		angles:RotateAroundAxis(direction, 90)
	end

	local offset = LocalToWorld(shape.head, angle_zero, vector_origin, angles)

	broom:SetRenderOrigin(floor - offset)
	broom:SetRenderAngles(angles)
	broom:SetupBones()
	broom:DrawModel()
end

-- Where the bristles are, going back and forth while sweeping
function SWEP:GetFloorPoint(client)
	local progress = math.Clamp((self:GetNextPrimaryFire() - CurTime()) / self.Primary.Delay, 0, 1)
	local forward = Angle(0, client:EyeAngles().y, 0):Forward()
	local position = client:GetPos() + forward * (34 + math.sin(progress * math.pi) * 18)

	local trace = util.TraceLine({
		start = position + Vector(0, 0, 32),
		endpos = position - Vector(0, 0, 24),
		filter = client,
		mask = MASK_SOLID
	})

	return trace.HitPos
end

function SWEP:DrawWorldModel()
	local client = self:GetOwner()

	if (!IsValid(client)) then
		self:DrawModel()
		return
	end

	local bone = client:LookupBone("ValveBiped.Bip01_R_Hand")
	local matrix = bone and client:GetBoneMatrix(bone)

	DrawBroom(matrix and matrix:GetTranslation() or client:WorldSpaceCenter(), self:GetFloorPoint(client))
end

function SWEP:ShouldDrawViewModel()
	return false
end

hook.Add("PostDrawOpaqueRenderables", "ixBroomFirstPerson", function(bDepth, bSkybox)
	if (bDepth or bSkybox) then return end

	local client = LocalPlayer()
	local weapon = IsValid(client) and client:Alive() and client:GetActiveWeapon()

	if (!IsValid(weapon) or weapon:GetClass() != "ix_broom" or client:ShouldDrawLocalPlayer()) then return end

	local angles = Angle(0, client:EyeAngles().y, 0)
	local grip = client:EyePos() + angles:Forward() * 10 + angles:Right() * 8 - Vector(0, 0, 20)

	DrawBroom(grip, weapon:GetFloorPoint(client))
end)
