local PLUGIN = PLUGIN

-- point sampled, clamped on both sides
local TEXTURE_FLAGS = 1 + 4 + 8

-- The picture is made this dark and then added to itself until it is as bright as before. The steps that get lost in the dark
-- one are what limits the colors. The adding is done in linear color space, so it takes (255 / COLOR_SHADE) ^ 2.2 times.
-- With a lower shade there are fewer colors, but everything dark turns black: at 45 that was already the case below 17 of 255.
local COLOR_SHADE = 90
local COLOR_TIMES = 10

local DITHER_MATRIX = {
	{-4, 0, -3, 1},
	{2, -2, 3, -1},
	{-3, 1, -4, 0},
	{3, -1, 2, -2}
}
local TILE_SIZE = 64

local width, height
local target, darkTarget, lightenTarget, darkenTarget
local material, darkMaterial, lightenMaterial, darkenMaterial
local lightenTile, darkenTile, lightenTileMaterial, darkenTileMaterial
local screenMaterial
local bBaked = false
local bDebug = false

local NORMAL_EXPOSURE = Vector(1, 1, 1)

local function createTarget(name, w, h)
	return GetRenderTargetEx(name, w, h, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_SHARED, TEXTURE_FLAGS, 0, IMAGE_FORMAT_BGR888)
end

local function createMaterial(name, texture, additive)
	return CreateMaterial(name .. "_mat", "UnlitGeneric", {
		["$basetexture"] = texture:GetName(),
		["$vertexcolor"] = 1,
		["$vertexalpha"] = 1,
		["$additive"] = additive or 0,
		["$ignorez"] = 1
	})
end

local function setup(w, h)
	width, height = w, h

	-- the size is in the names, or changing the resolution would keep using the old size
	local name = "ix_psx_" .. w .. "x" .. h

	target = createTarget(name, w, h)
	darkTarget = createTarget(name .. "_dark", w, h)
	lightenTarget = createTarget(name .. "_ditherplus", w, h)
	darkenTarget = createTarget(name .. "_ditherminus", w, h)

	material = createMaterial(name, target)
	darkMaterial = createMaterial(name .. "_dark", darkTarget, 1)
	lightenMaterial = createMaterial(name .. "_ditherplus", lightenTarget)
	darkenMaterial = createMaterial(name .. "_ditherminus", darkenTarget)

	lightenTile = createTarget("ix_psx_tileplus", TILE_SIZE, TILE_SIZE)
	darkenTile = createTarget("ix_psx_tileminus", TILE_SIZE, TILE_SIZE)
	lightenTileMaterial = createMaterial("ix_psx_tileplus", lightenTile)
	darkenTileMaterial = createMaterial("ix_psx_tileminus", darkenTile)

	screenMaterial = CreateMaterial("ix_psx_screen_mat", "UnlitGeneric", {
		["$basetexture"] = render.GetScreenEffectTexture():GetName(),
		["$ignorez"] = 1
	})

	bBaked = false
end

-- Drawing every pixel of the screen on its own would freeze the game on high resolutions, so it's only done for a small tile
local function bakeDither(tile, tileMaterial, texture, sign)
	render.PushRenderTarget(tile)
		render.Clear(0, 0, 0, 255)

		cam.Start2D()
			for x = 0, TILE_SIZE - 1 do
				for y = 0, TILE_SIZE - 1 do
					local value = math.max(DITHER_MATRIX[y % 4 + 1][x % 4 + 1] * sign, 0) * 2

					if value > 0 then
						surface.SetDrawColor(value, value, value, 255)
						surface.DrawRect(x, y, 1, 1)
					end
				end
			end
		cam.End2D()
	render.PopRenderTarget()

	render.PushRenderTarget(texture)
		render.Clear(0, 0, 0, 255)

		cam.Start2D()
			surface.SetMaterial(tileMaterial)
			surface.SetDrawColor(255, 255, 255, 255)

			for x = 0, width - 1, TILE_SIZE do
				for y = 0, height - 1, TILE_SIZE do
					surface.DrawTexturedRect(x, y, TILE_SIZE, TILE_SIZE)
				end
			end
		cam.End2D()
	render.PopRenderTarget()
end

local function drawDither()
	if !bBaked then
		bakeDither(lightenTile, lightenTileMaterial, lightenTarget, 1)
		bakeDither(darkenTile, darkenTileMaterial, darkenTarget, -1)
		bBaked = true
	end

	render.PushRenderTarget(target)
		render.OverrideBlend(true, BLEND_ONE, BLEND_ONE, BLENDFUNC_ADD)
		render.SetMaterial(lightenMaterial)
		render.DrawScreenQuad()

		render.OverrideBlend(true, BLEND_ONE, BLEND_ONE, BLENDFUNC_REVERSE_SUBTRACT)
		render.SetMaterial(darkenMaterial)
		render.DrawScreenQuad()

		render.OverrideBlend(false)
	render.PopRenderTarget()
end

local function drawMaterial(source, w, h, shade, times)
	cam.Start2D()
		surface.SetMaterial(source)
		surface.SetDrawColor(shade, shade, shade, 255)

		for _ = 1, times do
			surface.DrawTexturedRect(0, 0, w, h)
		end
	cam.End2D()
end

local function drawToTarget(texture, source, shade, times)
	render.PushRenderTarget(texture)
		render.Clear(0, 0, 0, 255)
		drawMaterial(source, width, height, shade, times)
	render.PopRenderTarget()
end

-- Replaces the normal pixelation, two different sizes of pixels on top of each other would look uneven
function PLUGIN:DrawPixelationEffect()
	if !self:IsPSXEnabled() then return end

	local screenWidth, screenHeight = ScrW(), ScrH()
	local h = math.min(ix.option.Get("psxResolution", 240), screenHeight)
	local w = math.Round(h * screenWidth / screenHeight)

	if w != width or h != height then
		setup(w, h)
	end

	-- the textures can get lost when alt tabbing out of fullscreen
	if !system.HasFocus() then
		bBaked = false
	end

	-- On maps with HDR the game multiplies everything that's drawn with this. The world already has it, and here the picture is
	-- drawn many times in a row, so it would get brighter every time.
	local exposure = render.GetToneMappingScaleLinear()
	render.SetToneMappingScaleLinear(NORMAL_EXPOSURE)

	if bDebug then
		bDebug = false
		print("Exposure of the map:", exposure)
		print("Resolution:", w, h)
	end

	render.UpdateScreenEffectTexture()

	render.PushFilterMin(TEXFILTER.POINT)
	render.PushFilterMag(TEXFILTER.POINT)

	drawToTarget(target, screenMaterial, 255, 1)

	if ix.option.Get("psxDither", true) then
		drawDither()
	end

	if ix.option.Get("psxColors", true) then
		drawToTarget(darkTarget, material, COLOR_SHADE, 1)
		drawToTarget(target, darkMaterial, 255, COLOR_TIMES)
	end

	drawMaterial(material, screenWidth, screenHeight, 255, 1)

	render.PopFilterMag()
	render.PopFilterMin()

	render.SetToneMappingScaleLinear(exposure)

	return true
end

concommand.Add("ix_psx_debug", function()
	bDebug = true
end)
