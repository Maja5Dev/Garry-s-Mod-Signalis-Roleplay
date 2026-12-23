local PLUGIN = PLUGIN

local DRAW_DISTANCE = 1500 * 1500
local LIGHT_DELAY = 1
local DIRT_COLOR = Vector(74, 60, 44)
local SMUDGES = {3, 5, 8} -- by level
local ALPHA = {110, 150, 190}

PLUGIN.dirt = PLUGIN.dirt or {}

local materials = {}

for i, texture in ipairs({"particle/smokesprites_0001", "particle/smokesprites_0004", "particle/smokesprites_0009"}) do
	local settings = {
		["$basetexture"] = texture,
		["$translucent"] = 1,
		["$vertexcolor"] = 1,
		["$vertexalpha"] = 1,
		["$nocull"] = 1
	}
	local material = CreateMaterial("ixDirt" .. i, "UnlitGeneric", settings)
	local base = material:GetTexture("$basetexture")

	if (!base or base:IsErrorTexture()) then
		settings["$basetexture"] = "particle/particle_glow_05"
		material = CreateMaterial("ixDirtPlain" .. i, "UnlitGeneric", settings)
	end

	materials[i] = material
end

-- The smudges are always the same for a spot, so sweeping takes some away instead of moving them around.
local function BuildSmudges(id, spot)
	local angles = spot.normal:Angle()
	local up, right = angles:Up(), angles:Right()

	spot.smudges = {}

	for i = 1, SMUDGES[spot.level] do
		local function Random(name, minimum, maximum)
			return util.SharedRandom("ixDirt" .. name .. i, minimum, maximum, id)
		end

		local size = spot.size * Random("size", 0.35, 0.7)
		local reach = (spot.size - size) * 0.5

		spot.smudges[i] = {
			pos = spot.pos + up * Random("up", -reach, reach) + right * Random("right", -reach, reach)
				+ spot.normal * (0.2 + i * 0.02),
			size = size,
			rotation = Random("rotation", 0, 360),
			material = materials[math.floor(Random("material", 1, #materials + 0.99))]
		}
	end
end

net.Receive("ixDirtSpot", function()
	local id = net.ReadUInt(16)
	local spot = {pos = net.ReadVector(), normal = net.ReadNormal(), level = net.ReadUInt(2), size = net.ReadUInt(8)}

	BuildSmudges(id, spot)
	PLUGIN.dirt[id] = spot
end)

net.Receive("ixDirtRemove", function()
	PLUGIN.dirt[net.ReadUInt(16)] = nil
end)

net.Receive("ixDirtClear", function()
	PLUGIN.dirt = {}
end)

-- The material ignores light, so dirt in dark rooms has to be darkened by hand
local function UpdateColor(spot)
	local light = render.GetLightColor(spot.pos + spot.normal * 4)

	spot.color = Color(
		DIRT_COLOR.x * math.Clamp(light.x * 2, 0.04, 1),
		DIRT_COLOR.y * math.Clamp(light.y * 2, 0.04, 1),
		DIRT_COLOR.z * math.Clamp(light.z * 2, 0.04, 1),
		ALPHA[spot.level]
	)
	spot.nextLight = RealTime() + LIGHT_DELAY
end

function PLUGIN:PostDrawOpaqueRenderables(bDepth, bSkybox)
	if (bDepth or bSkybox) then return end

	local eyePosition = EyePos()

	for _, spot in pairs(self.dirt) do
		if (spot.pos:DistToSqr(eyePosition) > DRAW_DISTANCE) then continue end

		if ((spot.nextLight or 0) < RealTime()) then
			UpdateColor(spot)
		end

		for _, smudge in ipairs(spot.smudges) do
			render.SetMaterial(smudge.material)
			render.DrawQuadEasy(smudge.pos, spot.normal, smudge.size, smudge.size, spot.color, smudge.rotation)
		end
	end
end
