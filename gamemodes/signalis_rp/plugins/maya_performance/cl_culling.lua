local PLUGIN = PLUGIN

-- scale: how many times its own size something has to be away to disappear
-- min: nothing disappears closer than this
local PRESETS = {
	low = {scale = 120, min = 1200},
	medium = {scale = 80, min = 800},
	high = {scale = 50, min = 500}
}

local CLASSES = {
	["prop_physics"] = true,
	["prop_physics_multiplayer"] = true,
	["prop_dynamic"] = true,
	["prop_dynamic_override"] = true,
	["prop_ragdoll"] = true
}

-- entities that are checked each frame, everything gets its turn within a fraction of a second
local BATCH_SIZE = 100
-- hidden things have to come a bit closer to show up again, or they would flicker at the edge
local RETURN_SCALE = 0.9
-- the view moved this much at once, like after a teleport or when looking through a camera
local JUMP_DISTANCE = 400

local eyePos
local zoom = 1
local lastPos

local queue = {}
local position = 1

function PLUGIN:IsPerformanceEnabled()
	return ix.config.Get("performanceEnabled", true)
end

function PLUGIN:GetCullingPreset()
	return self:IsPerformanceEnabled() and PRESETS[ix.option.Get("performanceCulling", "medium")] or nil
end

local function getRadius(entity)
	local model = entity:GetModel()

	if (entity.ixCullModel != model) then
		local mins, maxs = entity:GetRenderBounds()

		entity.ixCullModel = model
		entity.ixCullRadius = mins:Distance(maxs) / 2
	end

	return entity.ixCullRadius
end

-- parts of something are only hidden if the whole thing can be. This leaves out doors, people and what they carry
local function getRoot(entity)
	local parent = entity:GetParent()

	while (IsValid(parent)) do
		entity = parent
		parent = entity:GetParent()
	end

	return entity
end

local function canCull(entity)
	local class = entity:GetClass()

	return CLASSES[class] or class:sub(1, 3) == "ix_" or class:sub(1, 3) == "et_"
end

local function setCulled(entity, bCulled)
	entity.ixCulled = bCulled or nil
	entity:SetNoDraw(bCulled)
end

local function shouldCull(entity, preset)
	if (!canCull(entity) or entity:GetNW2Bool("ixNoCulling")) then return false end

	local root = getRoot(entity)
	if (root != entity and !canCull(root)) then return false end

	local radius = getRadius(entity)

	-- clothes of a corpse and the like should go together with it
	if (root != entity) then
		radius = math.max(radius, getRadius(root))
	end

	local limit = math.max(radius * preset.scale, preset.min) * zoom

	if (entity.ixCulled) then
		limit = limit * RETURN_SCALE
	end

	-- the origin can be on the other end of something long
	limit = limit + radius

	return entity:GetPos():DistToSqr(eyePos) > limit * limit
end

local function updateEntity(entity, preset)
	if (shouldCull(entity, preset)) then
		-- also hides it again if an update from the server has made it visible. If something else is hiding it, it's not ours
		if (!entity:GetNoDraw()) then
			setCulled(entity, true)
		end
	elseif (entity.ixCulled) then
		setCulled(entity, false)
	end
end

local function showEverything()
	for _, entity in ents.Iterator() do
		if (entity.ixCulled) then
			setCulled(entity, false)
		end
	end
end

-- the main view, wherever it comes from
function PLUGIN:RenderScene(origin, angles, fov)
	eyePos = origin
	-- looking through a scope makes everything bigger
	zoom = math.max(1 / math.tan(math.rad(fov) / 2), 1)
end

function PLUGIN:Think()
	local preset = self:GetCullingPreset()

	if (!preset) then
		if (self.bCulling) then
			self.bCulling = nil
			showEverything()
		end

		return
	end

	if (!eyePos) then return end

	self.bCulling = true

	local amount = BATCH_SIZE

	if (!lastPos or lastPos:DistToSqr(eyePos) > JUMP_DISTANCE * JUMP_DISTANCE) then
		queue = ents.GetAll()
		position = 1
		amount = #queue
	elseif (position > #queue) then
		queue = ents.GetAll()
		position = 1
	end

	lastPos = Vector(eyePos)

	local last = math.min(position + amount - 1, #queue)

	for i = position, last do
		local entity = queue[i]

		if (IsValid(entity)) then
			updateEntity(entity, preset)
		end
	end

	position = last + 1
end

concommand.Add("ix_performance_debug", function()
	local total, cullable, hidden = 0, 0, 0
	local classes = {}

	for _, entity in ents.Iterator() do
		total = total + 1

		if (canCull(entity)) then
			cullable = cullable + 1
		elseif (!entity:IsDormant() and !entity:GetNoDraw()) then
			classes[entity:GetClass()] = (classes[entity:GetClass()] or 0) + 1
		end

		if (entity.ixCulled) then
			hidden = hidden + 1
		end
	end

	print("Entities:", total)
	print("Can be hidden:", cullable)
	print("Hidden right now:", hidden)
	print("Render distance:", PLUGIN:GetRenderDistance() or "no limit")
	print("Most common visible ones that are never hidden:")

	local shown = 0

	for class, amount in SortedPairsByValue(classes, true) do
		print("", amount, class)
		shown = shown + 1

		if (shown == 10) then break end
	end
end)
