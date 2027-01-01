local PLUGIN = PLUGIN

-- how much of the render distance stays clear before the fog starts
local FOG_START = 0.5

local bNested = false

-- used by GM:CalcView of Helix
function PLUGIN:GetRenderDistance()
	if (!self:IsPerformanceEnabled()) then return end

	local distance = ix.option.Get("performanceRenderDistance", 6000)
	if (distance <= 0) then return end

	return math.max(distance, ix.config.Get("performanceMinDistance", 3000))
end

function PLUGIN:SetupWorldFog()
	if (bNested) then return end

	local distance = self:GetRenderDistance()
	if (!distance) then return end

	-- the weather goes first, it also dims the map in there
	bNested = true
	local bWeather = hook.Run("SetupWorldFog")
	bNested = false

	local fogStart, fogEnd = distance * FOG_START, distance
	local r, g, b = 0, 0, 0

	if (bWeather) then
		local weatherStart, weatherEnd = render.GetFogDistances()

		fogStart = math.min(fogStart, weatherStart)
		fogEnd = math.min(fogEnd, weatherEnd)
		r, g, b = render.GetFogColor()

		-- the sky shouldn't glow at the end of a corridor
		local outside = Nimbus and Nimbus.Outside or 1
		r, g, b = r * outside, g * outside, b * outside
	end

	render.FogMode(MATERIAL_FOG_LINEAR)
	render.FogStart(fogStart)
	render.FogEnd(fogEnd)
	render.FogMaxDensity(1)
	render.FogColor(r, g, b)

	return true
end
