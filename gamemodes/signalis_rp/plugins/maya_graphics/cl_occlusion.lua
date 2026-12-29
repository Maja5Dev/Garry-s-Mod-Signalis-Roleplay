local PLUGIN = PLUGIN

-- Darkens corners and the places where things touch each other. The game draws the depth of everything first, a shader
-- looks around every pixel for things that are in the way of the light, then the result is multiplied with the screen.

-- how far around a pixel it looks, in units
local RADIUS = 32
local STRENGTH = 2
-- the depth ends at 4000, so it has to be gone before that
local FADE_START = 2700
local FADE_LENGTH = 1000

-- point sample, clamp s, clamp t. The first pass has depth in its colors, which can't be mixed
local TARGET_FLAGS = bit.bor(1, 4, 8)

local bLoaded = false
local mounts = 0
local shaderID
local bShowOnly = false
local lastFrame = 0
local width, height
local target, material, blurMaterial

-- the game looks for shaders in here
local function isInstalled()
	return shaderID != nil and file.Exists("shaders/fxc/maya_graphics_ao" .. shaderID .. "_ps20b.vcs", "THIRDPARTY")
end

-- The game forgets addons that were mounted by a script as soon as someone subscribes to or unsubscribes from anything, and
-- it never tries a shader again that it couldn't find once. So they get a new name every time.
local function loadShaders()
	for _, name in ipairs(file.Find("maya_graphics_ao*.gma", "DATA")) do
		file.Delete(name)
	end

	bLoaded = false
	mounts = mounts + 1
	shaderID = os.time() .. "x" .. mounts

	local path = "maya_graphics_ao" .. shaderID .. ".gma"
	local addon = util.Base64Decode((PLUGIN.occlusionShaders:gsub("%s", "")))
		:gsub("maya_graphics_ao1_", "maya_graphics_ao" .. shaderID .. "_")
		:gsub("maya_graphics_aoblur1_", "maya_graphics_aoblur" .. shaderID .. "_")
		:sub(1, -5)

	-- an addon ends with the checksum of everything before it
	local checksum = tonumber(util.CRC(addon))

	for i = 0, 3 do
		addon = addon .. string.char(math.floor(checksum / 256 ^ i) % 256)
	end

	file.Write(path, addon)
	game.MountGMA("data/" .. path)

	-- without its shader the material would be a white screen
	bLoaded = isInstalled()
	-- makes new materials with the new names
	width = nil
end

local function createMaterial(name, shader)
	return CreateMaterial(name, "screenspace_general", {
		["$pixshader"] = shader,
		["$basetexture"] = "_rt_ResolvedFullFrameDepth",
		["$texture1"] = "_rt_ResolvedFullFrameDepth",
		["$ignorez"] = 1,
		-- these are numbers and not colors, so there's no gamma
		["$linearread_basetexture"] = 1,
		["$linearread_texture1"] = 1,
		["$linearwrite"] = 1
	})
end

local function setup()
	width, height = ScrW(), ScrH()

	local halfWidth, halfHeight = math.floor(width / 2), math.floor(height / 2)

	-- the size is in the name, or changing the resolution would keep using the old size
	target = GetRenderTargetEx("ixGraphicsOcclusion" .. width .. "x" .. height, halfWidth, halfHeight, RT_SIZE_LITERAL,
		MATERIAL_RT_DEPTH_NONE, TARGET_FLAGS, 0, IMAGE_FORMAT_RGBA8888)

	material = createMaterial("ixGraphicsOcclusion" .. shaderID, "maya_graphics_ao" .. shaderID .. "_ps20b")
	blurMaterial = createMaterial("ixGraphicsOcclusionBlur" .. shaderID, "maya_graphics_aoblur" .. shaderID .. "_ps20b")

	material:SetFloat("$c0_z", RADIUS)
	material:SetFloat("$c1_x", 1 / width)
	material:SetFloat("$c1_y", 1 / height)
	material:SetFloat("$c1_z", halfWidth)
	material:SetFloat("$c1_w", halfHeight)
	material:SetFloat("$c2_x", FADE_START)
	material:SetFloat("$c2_y", 1 / FADE_LENGTH)

	blurMaterial:SetFloat("$c0_x", 1 / halfWidth)
	blurMaterial:SetFloat("$c0_y", 1 / halfHeight)
end

function PLUGIN:IsOcclusionEnabled()
	return bLoaded and self:IsEnabled() and ix.option.Get("graphicsOcclusion", 1) > 0
end

-- the game only draws the depth when something asks for it
function PLUGIN:NeedsDepthPass()
	if self:IsOcclusionEnabled() then
		return true
	end
end

-- cameras, mirrors and water draw the world as well, but the depth is only from the eyes
local function isMainView()
	if EyePos():DistToSqr(MainEyePos()) > 1 then return false end

	local current = render.GetRenderTarget()

	return !current or !current:GetName():lower():find("water", 1, true)
end

-- Before glass, sprites and the weapon in your hands, those aren't in the depth and would get the shade of what's behind
-- bSkybox is also true for the normal view whenever the 2D sky could be visible, so only the 3D one can be skipped
function PLUGIN:PostDrawOpaqueRenderables(bDepth, bSkybox, b3DSkybox)
	if bDepth or b3DSkybox or !self:IsOcclusionEnabled() then return end
	if lastFrame == FrameNumber() or !isMainView() then return end

	lastFrame = FrameNumber()

	if width != ScrW() or height != ScrH() then
		setup()
	end

	local depth = render.GetResolvedFullFrameDepth()
	local tangent = math.tan(math.rad(render.GetViewSetup().fov / 2))

	material:SetTexture("$basetexture", depth)
	material:SetFloat("$c0_x", tangent)
	material:SetFloat("$c0_y", tangent * height / width)
	material:SetFloat("$c0_w", STRENGTH * ix.option.Get("graphicsOcclusion", 1))

	-- this shader always writes depth, which would hide everything that's drawn after it
	render.OverrideDepthEnable(true, false)

	render.PushRenderTarget(target)
		render.SetMaterial(material)
		render.DrawScreenQuad()
	render.PopRenderTarget()

	blurMaterial:SetTexture("$basetexture", target)
	blurMaterial:SetTexture("$texture1", depth)

	if !bShowOnly then
		render.OverrideBlend(true, BLEND_DST_COLOR, BLEND_ZERO, BLENDFUNC_ADD, BLEND_ZERO, BLEND_ONE, BLENDFUNC_ADD)
	end

	render.SetMaterial(blurMaterial)
	render.DrawScreenQuad()

	render.OverrideBlend(false)
	render.OverrideDepthEnable(false, false)
end

function PLUGIN:GameContentChanged()
	-- mounting the shaders is a change as well, so only when they worked before and are really gone now
	if bLoaded and !isInstalled() then
		loadShaders()
	end
end

loadShaders()

concommand.Add("ix_graphics_occlusion", function()
	bShowOnly = !bShowOnly

	print("Shaders found by the game:", isInstalled(), shaderID)
	print("Showing only the ambient occlusion:", bShowOnly)
end)
