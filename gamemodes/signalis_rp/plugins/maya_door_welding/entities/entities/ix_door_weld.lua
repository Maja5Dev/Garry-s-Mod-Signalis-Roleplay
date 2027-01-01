-- The weld on a door. Forward is out of the door, up is along the seam.

ENT.Type = "anim"
ENT.PrintName = "Door Weld"
ENT.Category = "Helix"
ENT.Spawnable = false
ENT.DisableDuplicator = true
ENT.bNoPersist = true -- the plugin saves it itself
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:SetupDataTables()
	self:NetworkVar("Float", 0, "Progress")
	self:NetworkVar("Float", 1, "Length")
	self:NetworkVar("Float", 2, "Front") -- how far away the surface is on each side
	self:NetworkVar("Float", 3, "Back")
	self:NetworkVar("Float", 4, "LastWork")
end

-- the end of the weld on the side of the position, and the way out of the door there
function ENT:GetTip(position)
	local normal = self:GetForward()
	local distance = self:GetFront()

	if ((position - self:GetPos()):Dot(normal) < 0) then
		normal, distance = -normal, self:GetBack()
	end

	return self:GetPos() + normal * (distance + 0.3) + self:GetUp() * self:GetLength() * (self:GetProgress() - 0.5), normal
end

if (SERVER) then
	function ENT:Initialize()
		-- entities without a model aren't sent to clients
		self:SetModel("models/props_junk/popcan01a.mdl")
		self:SetSolid(SOLID_NONE)
		self:SetMoveType(MOVETYPE_NONE)
		self:DrawShadow(false)
	end

	function ENT:UpdateDoors()
		for _, door in ipairs(self.ixDoors) do
			ix.plugin.Get("maya_door_welding"):UpdateDoor(door)
		end
	end

	function ENT:Finish()
		self.bDone = true
		self:SetProgress(1)
		self:UpdateDoors()
	end

	-- It only holds once all of it is welded, and until all of it is cut
	function ENT:AddProgress(client, amount)
		local progress = math.Clamp(self:GetProgress() + amount, 0, 1)

		self:SetProgress(progress)
		self:SetLastWork(CurTime())

		if (progress >= 1 and !self.bDone) then
			self:Finish()
			self:EmitSound("physics/metal/metal_solid_strain3.wav", 65)

			ix.plugin.Get("maya_door_welding"):SaveDoors()
			ix.log.Add(client, "doorWeld", self.ixDoors[1])
		elseif (progress <= 0) then
			if (self.bDone) then
				ix.log.Add(client, "doorWeldCut", self.ixDoors[1])
			end

			self.ixDoors[1]:EmitSound("physics/metal/metal_box_break2.wav", 65)
			self:Remove()
		end
	end

	-- an unfinished weld breaks when the door opens
	function ENT:Think()
		if (!self.bDone and self.ixDoors and !ix.plugin.Get("maya_door_welding"):IsClosed(self.ixDoors)) then
			self:Remove()
		end

		self:NextThink(CurTime() + 0.5)
		return true
	end

	function ENT:OnDoorBlasted()
		self:Remove()
	end

	function ENT:OnRemove()
		ix.plugin.Get("maya_door_welding"):Detach(self, "ixWeld")
	end

	return
end

local MATERIAL = Material("models/signalis_rp/weld")
local GLOW = Material("sprites/light_glow02_add")
local DRAW_DISTANCE = 2048 * 2048
local STEP = 5
local WIDTH = 1.8
local COOL_TIME = 15
local HOT_LENGTH = 14
local LIGHT_DELAY = 0.5

function ENT:Initialize()
	self:SetRenderBounds(Vector(-200, -200, -200), Vector(200, 200, 200))
	self.light = {}
end

-- the material isn't lit by the game
function ENT:GetLight(index, position, normal)
	local light = self.light[index]

	if (!light or light.time < CurTime()) then
		local color = render.ComputeLighting(position + normal, normal) + render.ComputeDynamicLighting(position + normal, normal)

		light = {
			time = CurTime() + LIGHT_DELAY + math.Rand(0, 0.2),
			color = Color(
				math.min(color.x ^ 0.45 * 255, 255),
				math.min(color.y ^ 0.45 * 255, 255),
				math.min(color.z ^ 0.45 * 255, 255)
			)
		}

		self.light[index] = light
	end

	return light.color
end

function ENT:DrawTranslucent()
	local eye = EyePos()
	if (eye:DistToSqr(self:GetPos()) > DRAW_DISTANCE) then return end

	local tip, normal = self:GetTip(eye)
	local up, right = self:GetUp(), self:GetRight()
	local length = self:GetLength() * self:GetProgress()
	local start = tip - up * length
	local steps = math.ceil(length / STEP)
	local side = normal:Dot(self:GetForward()) > 0 and 0 or 1000

	if (steps < 1) then return end

	render.SetMaterial(MATERIAL)
	render.StartBeam(steps + 1)

	for i = 0, steps do
		local distance = math.min(i * STEP, length)
		-- nobody welds in a perfectly straight line
		local position = start + up * distance + right * math.sin(i * 12.9) * 0.3

		render.AddBeam(position, WIDTH, distance / (WIDTH * 4), self:GetLight(side + i, position, normal))
	end

	render.EndBeam()

	local heat = 1 - (CurTime() - self:GetLastWork()) / COOL_TIME
	if (self:GetLastWork() == 0 or heat <= 0) then return end

	local hot = math.min(HOT_LENGTH, length)
	local color = Color(255 * heat, (60 + 90 * heat) * heat, 30 * heat * heat)

	render.SetMaterial(GLOW)
	render.DrawBeam(tip - up * hot + normal * 0.2, tip + up + normal * 0.2, WIDTH * 2.5, 0.2, 0.8, color)
end
