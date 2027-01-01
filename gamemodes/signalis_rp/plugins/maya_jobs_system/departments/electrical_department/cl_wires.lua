local PLUGIN = PLUGIN

local WIRE_MATERIAL = Material("signalis/cable/wire")
local WIRE_COLOR = Color(255, 255, 255)
local WIRE_WIDTH = 2
local TEXTURE_LENGTH = 32 -- units of wire until the texture repeats
local DRAW_DISTANCE = 3000
local DRAW_MARGIN = Vector(DRAW_DISTANCE, DRAW_DISTANCE, DRAW_DISTANCE)
local SAG = 0.06 -- how far a wire hangs down, compared to its length
local CURVE_STEPS = 8

PLUGIN.wires = PLUGIN.wires or {}

local function GetEndPosition(wireEnd)
	local entity = Entity(wireEnd.index)

	return IsValid(entity) and !entity:IsDormant() and entity:WorldSpaceCenter() or wireEnd.pos
end

-- Wires between two pins hang a little. Broken ones are cut in the middle and hang straight down from both sides.
local function AddCurve(points, from, to)
	local length = from:Distance(to)

	for i = 1, CURVE_STEPS do
		local fraction = i / CURVE_STEPS
		local point = LerpVector(fraction, from, to)
		point.z = point.z - math.sin(fraction * math.pi) * length * SAG
		points[#points + 1] = point
	end
end

-- Where the texture is at every point, so it doesn't have to be measured again each time it's drawn
local function MeasureLine(points)
	local distance = 0
	local coordinates = {0}

	for i = 2, #points do
		distance = distance + points[i]:Distance(points[i - 1])
		coordinates[i] = distance / TEXTURE_LENGTH
	end

	points.coordinates = coordinates

	return points
end

local function BuildWire(wire)
	local corners = {GetEndPosition(wire.a)}

	for _, point in ipairs(wire.points) do
		corners[#corners + 1] = point
	end

	corners[#corners + 1] = GetEndPosition(wire.b)
	wire.lines = {}

	local broken = wire.broken and math.floor(#corners / 2) or 0
	local line = {corners[1]}

	wire.mins, wire.maxs = Vector(corners[1]), Vector(corners[1])

	for i = 1, #corners - 1 do
		local from, to = corners[i], corners[i + 1]

		if (i == broken) then
			local drop = Vector(0, 0, math.min(from:Distance(to) * 0.4, 48))

			line[#line + 1] = LerpVector(0.15, from, to) - drop
			wire.lines[#wire.lines + 1] = line
			line = {LerpVector(0.85, from, to) - drop, to}
			wire.sparkPosition = line[1]
		else
			AddCurve(line, from, to)
		end

		wire.mins = Vector(math.min(wire.mins.x, to.x), math.min(wire.mins.y, to.y), math.min(wire.mins.z, to.z))
		wire.maxs = Vector(math.max(wire.maxs.x, to.x), math.max(wire.maxs.y, to.y), math.max(wire.maxs.z, to.z))
	end

	wire.lines[#wire.lines + 1] = line
	wire.builtFrom, wire.builtTo = corners[1], corners[#corners]
	wire.drawMins, wire.drawMaxs = wire.mins - DRAW_MARGIN, wire.maxs + DRAW_MARGIN

	for _, points in ipairs(wire.lines) do
		MeasureLine(points)
	end
end

local function DrawLine(points)
	local coordinates = points.coordinates

	render.StartBeam(#points)

	for i = 1, #points do
		render.AddBeam(points[i], WIRE_WIDTH, coordinates[i], WIRE_COLOR)
	end

	render.EndBeam()
end

function PLUGIN:PostDrawOpaqueRenderables(bDepth, bSkybox)
	if (bDepth or bSkybox) then return end

	local eyePosition = EyePos()
	render.SetMaterial(WIRE_MATERIAL)

	for _, wire in pairs(self.wires) do
		-- An end can move, or come into view somewhere other than where the server last said it was
		if (!wire.lines or GetEndPosition(wire.a) != wire.builtFrom or GetEndPosition(wire.b) != wire.builtTo) then
			BuildWire(wire)
		end

		if (!eyePosition:WithinAABox(wire.drawMins, wire.drawMaxs)) then continue end

		for _, line in ipairs(wire.lines) do
			DrawLine(line)
		end
	end

	if (self.carriedPoints) then
		local client = LocalPlayer()
		local points = table.Copy(self.carriedPoints)
		points[#points + 1] = client:EyePos() + client:GetAimVector() * 24 - Vector(0, 0, 12)

		DrawLine(MeasureLine(points))
	end
end

timer.Create("ixElectricalWireSparks", 3, 0, function()
	for _, wire in pairs(PLUGIN.wires) do
		if (!wire.broken or !wire.sparkPosition or math.random() > 0.5
		or EyePos():DistToSqr(wire.sparkPosition) > DRAW_DISTANCE * DRAW_DISTANCE) then
			continue
		end

		local effect = EffectData()
		effect:SetOrigin(wire.sparkPosition)
		effect:SetMagnitude(1)
		effect:SetScale(1)
		effect:SetRadius(2)
		util.Effect("Sparks", effect)
	end
end)

net.Receive("ixElectricalWire", function()
	local id = net.ReadUInt(16)
	local wire = {broken = net.ReadBool(), points = {}}

	for _, key in ipairs({"a", "b"}) do
		wire[key] = {index = net.ReadUInt(16), pos = net.ReadVector(), name = net.ReadString()}
	end

	for i = 1, net.ReadUInt(5) do
		wire.points[i] = net.ReadVector()
	end

	PLUGIN.wires[id] = wire
	hook.Run("ElectricalWiresChanged")
end)

net.Receive("ixElectricalWireRemove", function()
	PLUGIN.wires[net.ReadUInt(16)] = nil
	hook.Run("ElectricalWiresChanged")
end)

net.Receive("ixElectricalWireClear", function()
	PLUGIN.wires = {}
	hook.Run("ElectricalWiresChanged")
end)

net.Receive("ixElectricalWireCarry", function()
	if (!net.ReadBool()) then
		PLUGIN.carriedPoints = nil
		return
	end

	local points = {net.ReadVector()}

	for i = 1, net.ReadUInt(5) do
		points[i + 1] = net.ReadVector()
	end

	PLUGIN.carriedPoints = points
end)
