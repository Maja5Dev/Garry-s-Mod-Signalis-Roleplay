
local PLUGIN = PLUGIN

PLUGIN.name = "Cold Status"
PLUGIN.author = "Maya"
PLUGIN.description = "Adds /Cold and /ColdClear to toggle a cold vignette on a character's screen."

ix.chat.Register("coldstatus", {
	deadCanChat = true,
	OnChatAdd = function(self, speaker, text)
		chat.AddText(Color(150, 200, 245), text)
	end
})

local cold_status_text = "A bitter cold sets in against your skin. It's freezing here, difficult to endure for too long."

CAMI.RegisterPrivilege({
	Name = "Manage Cold Status",
	MinAccess = "admin"
})

-- The name is taken as text so that names with spaces work without quotation marks.
local function setCold(name, bCold)
	name = string.Trim(name)

	if (name == "") then
		return "@invalidArg", 1
	end

	local target = ix.util.FindPlayer(name)
	local character = IsValid(target) and target:GetCharacter()

	if (!character) then
		return "@charNoExist"
	end

	-- Character data is saved and networked to its owner, so the status survives relogs and character swaps.
	character:SetData("cold", bCold or nil)

	if (bCold) then
		target:Notify(cold_status_text)
        ix.chat.Send(target, "coldstatus", cold_status_text, false, {target})
	end

	return character:GetName() .. (bCold and " is now cold." or " is no longer cold.")
end

ix.command.Add("Cold", {
	description = "Give a character the cold status, adding a cold vignette to their screen.",
	adminOnly = true,
    privilege = "Manage Cold Status",
	arguments = ix.type.text,
	suggestions = {"character"},
	OnRun = function(self, client, name)
		return setCold(name, true)
	end
})

ix.command.Add("ColdClear", {
	description = "Remove the cold status from a character.",
	adminOnly = true,
    privilege = "Manage Cold Status",
	arguments = ix.type.text,
	suggestions = {"character"},
	OnRun = function(self, client, name)
		return setCold(name, false)
	end
})

if (CLIENT) then
	local COLD_COLOR = Color(150, 200, 245)
	local MAX_ALPHA = 25 -- opacity in the very corners at an intensity of 1 (freezing goes above that), the middle of each edge is roughly a third of this
	local INNER_RADIUS = 0.75 -- where the effect starts, 0 is the center of the screen and 1 is the edge

	local OUTER_RADIUS = math.sqrt(2) -- reaches the corners
	local SEGMENTS = 40
	local RINGS = 8

	local material = CreateMaterial("ixColdVignette", "UnlitGeneric", {
		["$basetexture"] = "vgui/white",
		["$vertexcolor"] = 1,
		["$vertexalpha"] = 1,
		["$translucent"] = 1,
		["$ignorez"] = 1,
		["$nocull"] = 1
	})

	local intensity = 0
	local rings, ringAlpha = {}, {}
	local quads = {} -- only the ones that are on the screen, most of the outer rings isn't
	local lastWidth, lastHeight

	-- Builds oval rings around the center of the screen, each one slightly more opaque than the last.
	local function buildRings(width, height)
		for ring = 0, RINGS do
			local fraction = ring / RINGS
			local radius = Lerp(fraction, INNER_RADIUS, OUTER_RADIUS)
			local points = {}

			for segment = 0, SEGMENTS do
				-- pushed out slightly so the flat sides between points still cover the corners
				local angle = segment / SEGMENTS * math.pi * 2
				local scale = radius * 1.01

				points[segment] = Vector(
					width * 0.5 * (1 + math.cos(angle) * scale),
					height * 0.5 * (1 + math.sin(angle) * scale),
					0
				)
			end

			rings[ring] = points
			ringAlpha[ring] = fraction * fraction * (3 - 2 * fraction) -- smoothstep, avoids visible borders
		end

		quads = {}

		for ring = 1, RINGS do
			local inner, outer = rings[ring - 1], rings[ring]

			for segment = 1, SEGMENTS do
				local a, b, c, d = inner[segment - 1], outer[segment - 1], outer[segment], inner[segment]

				if (math.max(a.x, b.x, c.x, d.x) > 0 and math.min(a.x, b.x, c.x, d.x) < width
				and math.max(a.y, b.y, c.y, d.y) > 0 and math.min(a.y, b.y, c.y, d.y) < height) then
					quads[#quads + 1] = {a, b, c, d, ringAlpha[ring - 1], ringAlpha[ring]}
				end
			end
		end

		lastWidth, lastHeight = width, height
	end

	local meshPosition, meshTexCoord, meshColor, meshAdvance = mesh.Position, mesh.TexCoord, mesh.Color, mesh.AdvanceVertex
	local red, green, blue = COLD_COLOR.r, COLD_COLOR.g, COLD_COLOR.b

	local function addVertex(position, alpha)
		meshPosition(position)
		meshTexCoord(0, 0, 0)
		meshColor(red, green, blue, alpha)
		meshAdvance()
	end

	function PLUGIN:HUDPaint()
		local client = LocalPlayer()
		local character = client:GetCharacter()
		-- facilityCold comes from the maintenance department, while the heating is broken
		local bCold = character and client:Alive()
			and (character:GetData("cold", false) or client:GetLocalVar("facilityCold", false))

		-- being chilled or freezing looks the same, just stronger the worse it is. From the advanced healing system
		local frost = KAHS_GetScreenEffect and KAHS_GetScreenEffect("frost") or 0

		intensity = math.Approach(intensity, math.max(bCold and 1 or 0, frost), FrameTime() * 0.5)

		if (intensity <= 0) then return end

		local width, height = ScrW(), ScrH()

		if (width != lastWidth or height != lastHeight) then
			buildRings(width, height)
		end

		local alpha = MAX_ALPHA * intensity

		render.SetMaterial(material)
		mesh.Begin(MATERIAL_QUADS, #quads)

		for i = 1, #quads do
			local quad = quads[i]
			local innerAlpha, outerAlpha = quad[5] * alpha, quad[6] * alpha

			addVertex(quad[1], innerAlpha)
			addVertex(quad[2], outerAlpha)
			addVertex(quad[3], outerAlpha)
			addVertex(quad[4], innerAlpha)
		end

		mesh.End()
	end
end
