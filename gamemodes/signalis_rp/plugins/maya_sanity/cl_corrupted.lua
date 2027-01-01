local PLUGIN = PLUGIN

-- The insane see other people as corrupted Replikas. Only this client draws them like that, nobody's real model is ever changed.
--
-- It starts with short glimpses of who they really are in between. The longer someone is insane, the rarer those get.

local CORRUPTED = "models/maya/corrupted/"

-- a model without its own corrupted version gets one that has about the same size, or the limbs would be stretched
local SMALL = {"klbr", "sglr", "sptr"}
local MEDIUM = {"lstr", "eulr", "tubr", "abtr", "adlr"}
local TALL = {"stcr", "fklr"}

local sizes = {
	artemiy = SMALL, mae = SMALL, ersel = SMALL, facilitator = SMALL, sandra = SMALL, ulrike = SMALL, choir_cantor = SMALL,
	shbr = TALL, vance_shbr = TALL, psou_raider_shbr = TALL, krhr = TALL,
	mnhr_bare = {"star"} -- not built like the other Mynahs
}

local seen = {} -- [player or ragdoll] = {bCorrupted, next, flash, model, path, bOwn, previous, override}
local looks = {} -- [model] = {names, bOwn}, false for those who are corrupted already

local function isInsane(client)
	return client:Alive() and client:GetCharacter() and client:GetSanityLevel() == 1
		and ix.config.Get("sanityHallucinations", true) and ix.config.Get("sanityCorrupted", true)
end

local function isInstalled(name)
	return file.Exists(CORRUPTED .. name .. ".mdl", "GAME")
end

local function getLook(model)
	model = model:lower():gsub("\\", "/")

	if looks[model] == nil then
		local name = model:GetFileFromFilename():gsub("%.mdl$", "")
		local names, bOwn = {}, false

		if model:find(CORRUPTED, 1, true) or name:find("_corrupted", 1, true) then
			looks[model] = false
			return false
		end

		if !sizes[name] then
			-- eulr_guard, nat_star and so on have the name of their unit somewhere in there
			for part in name:gmatch("[^_]+") do
				if isInstalled(part) then
					names, bOwn = {part}, true
					break
				end
			end
		end

		if !bOwn then
			for _, other in ipairs(sizes[name] or MEDIUM) do
				if isInstalled(other) then
					table.insert(names, other)
				end
			end
		end

		looks[model] = #names > 0 and {names = names, bOwn = bOwn} or false
	end

	return looks[model]
end

-- the player a ragdoll belongs to, or the player themselves
local function getOwner(entity)
	return entity:IsPlayer() and entity or entity:GetNetVar("player")
end

-- always the same one for the same character
local function getPath(entity)
	local look = getLook(entity:GetModel() or "")
	if !look then return end

	local owner = getOwner(entity)
	local character = IsValid(owner) and owner:GetCharacter()
	local id = character and character:GetID() or entity:EntIndex()

	return CORRUPTED .. look.names[id % #look.names + 1] .. ".mdl", look.bOwn
end

local function removeModel(info)
	if IsValid(info.model) then
		info.model:Remove()
	end

	info.model = nil
end

-- they keep their hair and headgear, like the real ones do
local function copyLook(entity, info)
	if !info.bOwn then return end

	info.model:SetSkin(entity:GetSkin() or 0)

	for _, group in ipairs(entity:GetBodyGroups()) do
		local index = info.model:FindBodygroupByName(group.name)

		if index > -1 and info.model:GetBodygroupCount(index) == group.num then
			info.model:SetBodygroup(index, entity:GetBodygroup(group.id))
		end
	end
end

local function updateModel(entity, info)
	local path, bOwn = getPath(entity)

	if path != info.path then
		removeModel(info)
		info.path, info.bOwn = path, bOwn
	end

	if !path then return end

	if !IsValid(info.model) then
		local model = ClientsideModel(path, RENDERGROUP_OTHER)
		if !IsValid(model) then return end

		-- only drawn by hand, in place of the real one
		model:SetNoDraw(true)
		info.model = model
	end

	-- it can lose them when they leave the area the client knows about
	if info.model:GetParent() != entity then
		info.model:SetPos(entity:GetPos())
		info.model:SetParent(entity)
		info.model:AddEffects(EF_BONEMERGE)
	end

	copyLook(entity, info)
end

local function isShown(info)
	if !IsValid(info.model) then return false end

	-- the change flashes back once, right before it stays
	if info.flash and ix.option.Get("sanityFlashes", true) then
		local time = CurTime() - info.flash

		if time > 0.1 and time < 0.28 then
			return !info.bCorrupted
		end
	end

	return info.bCorrupted
end

local function drawCorrupted(entity, info, flags)
	-- the torn shell and the dirt are for the materials of the real model
	render.MaterialOverrideByIndex()

	entity:SetupBones()
	info.model:DrawModel(flags)
end

-- players can be stopped from drawing, ragdolls need this
local function overrideRagdoll(entity, info)
	if info.override and entity.RenderOverride == info.override then return end

	local previous = entity.RenderOverride

	info.previous = previous
	info.override = function(self, flags)
		if isShown(info) then
			drawCorrupted(self, info, flags)
		elseif previous then
			previous(self, flags)
		else
			self:DrawModel(flags)
		end
	end

	entity.RenderOverride = info.override
end

local function forget(entity)
	local info = seen[entity]

	removeModel(info)

	if IsValid(entity) and info.override and entity.RenderOverride == info.override then
		entity.RenderOverride = info.previous
	end

	seen[entity] = nil
end

local function forgetEveryone()
	for entity in pairs(seen) do
		forget(entity)
	end
end

local function update(entity)
	local info = seen[entity]
	local pressure = PLUGIN:GetPressure()

	if !info then
		local owner = getOwner(entity)
		local known = owner != entity and IsValid(owner) and seen[owner]

		-- falling over doesn't change what you see in them, and not everyone turns at once
		info = {
			bCorrupted = known and known.bCorrupted or false,
			next = known and known.next or CurTime() + math.Rand(0.5, 6)
		}
		seen[entity] = info
	end

	if info.next < CurTime() then
		info.bCorrupted = !info.bCorrupted
		info.flash = CurTime()

		-- how long they stay like that, see cl_buildup.lua for the pressure
		info.next = CurTime() + (info.bCorrupted and math.Rand(15, 30) * Lerp(pressure, 1, 4)
			or math.Rand(3, 6) * Lerp(pressure, 1, 0.1))
	end

	updateModel(entity, info)

	if !entity:IsPlayer() then
		overrideRagdoll(entity, info)
	end
end

timer.Create("ixSanityCorrupted", 0.25, 0, function()
	local client = LocalPlayer()
	if !IsValid(client) or !client.GetCharacter then return end

	if !isInsane(client) then
		forgetEveryone()
		return
	end

	local present = {}

	for _, other in ipairs(player.GetAll()) do
		if other != client and other:Alive() and other:GetCharacter() and !other:IsDormant() then
			present[other] = true
		end
	end

	-- the unconscious and the dead
	for _, ragdoll in ipairs(ents.FindByClass("prop_ragdoll")) do
		local owner = ragdoll:GetNetVar("player")

		if (IsValid(owner) or ragdoll:GetNetVar("corpse")) and owner != client and !ragdoll:IsDormant() then
			present[ragdoll] = true
		end
	end

	for entity in pairs(present) do
		update(entity)
	end

	-- after that, so a body still knows how its owner looked
	for entity in pairs(seen) do
		if !IsValid(entity) or !present[entity] then
			forget(entity)
		end
	end
end)

-- not a function of the plugin, so everything that moves their head or hides them has already run
hook.Add("PrePlayerDraw", "ixSanityCorrupted", function(other, flags)
	local info = seen[other]

	if info and isShown(info) then
		drawCorrupted(other, info, flags)
		return true
	end
end)
