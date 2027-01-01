local PLUGIN = PLUGIN

local FRAMERATE = 24
-- models always snap to the pixels of a real PS1, on higher resolutions it would barely be visible
local SNAP_HEIGHT = 240

local bAnimations, bSnapping = false, false

local eyePos, eyeForward, eyeRight, eyeUp

-- only the main view, so that cameras and mirrors don't move the models
function PLUGIN:RenderScene(origin, angles)
	if !bSnapping then return end

	eyePos = origin
	eyeForward, eyeRight, eyeUp = angles:Forward(), angles:Right(), angles:Up()
end

local function snapBones(entity, count)
	if !eyePos then return end

	-- fov_unscaled is for a 4:3 screen, this makes it the vertical one
	local tangent = math.tan(math.rad(render.GetViewSetup().fov_unscaled) / 2) * 0.75
	local scale = SNAP_HEIGHT / 2 / tangent

	for i = 0, count - 1 do
		local matrix = entity:GetBoneMatrix(i)
		if !matrix then continue end

		local offset = matrix:GetTranslation() - eyePos
		local depth = offset:Dot(eyeForward)
		if depth <= 1 then continue end

		local pixel = depth / scale
		local x = math.Round(offset:Dot(eyeRight) / pixel) * pixel
		local y = math.Round(offset:Dot(eyeUp) / pixel) * pixel

		matrix:SetTranslation(eyePos + eyeForward * depth + eyeRight * x + eyeUp * y)
		entity:SetBoneMatrix(i, matrix)
	end
end

local function buildBones(entity, count)
	if !bAnimations then
		snapBones(entity, count)
		return
	end

	-- the pose is relative to the entity, so it still moves and turns smoothly
	local base = Matrix()
	base:SetTranslation(entity:GetPos())
	base:SetAngles(entity:GetRenderAngles() or entity:GetAngles())

	local tick = math.floor(CurTime() * FRAMERATE)
	local model = entity:GetModel()
	local pose = entity.ixPSXPose

	if pose and pose.tick == tick and pose.model == model then
		for i = 0, count - 1 do
			if pose[i] and entity:GetBoneMatrix(i) then
				entity:SetBoneMatrix(i, base * pose[i])
			end
		end

		return
	end

	if bSnapping then
		snapBones(entity, count)
	end

	local inverse = base:GetInverseTR()

	pose = {tick = tick, model = model}
	entity.ixPSXPose = pose

	for i = 0, count - 1 do
		local matrix = entity:GetBoneMatrix(i)

		if matrix then
			pose[i] = inverse * matrix
		end
	end
end

local function addBones(entity)
	if !IsValid(entity) or entity.ixPSXBones then return end

	entity.ixPSXBones = entity:AddCallback("BuildBonePositions", buildBones)
end

local function removeBones(entity)
	if !IsValid(entity) or !entity.ixPSXBones then return end

	entity:RemoveCallback("BuildBonePositions", entity.ixPSXBones)
	entity.ixPSXBones = nil
	entity.ixPSXPose = nil
end

function PLUGIN:UpdateBones()
	bAnimations = self.bPSXActive and ix.option.Get("psxAnimations", true)
	bSnapping = self.bPSXActive and ix.option.Get("psxBoneSnapping", true)

	for _, entity in ents.Iterator() do
		-- also gets rid of the old one after a lua refresh
		removeBones(entity)

		if bAnimations or bSnapping then
			addBones(entity)
		end
	end
end

function PLUGIN:NetworkEntityCreated(entity)
	if bAnimations or bSnapping then
		addBones(entity)
	end
end

-- this file starts from nothing again after a lua refresh
if PLUGIN.bPSXActive then
	PLUGIN:UpdateBones()
end
