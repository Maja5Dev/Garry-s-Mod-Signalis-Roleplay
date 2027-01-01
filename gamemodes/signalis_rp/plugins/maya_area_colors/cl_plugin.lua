local PLUGIN = PLUGIN

local UPDATE_TIME = 0.25
local FADE_SPEED = 1.5
local UNKNOWN_TIME = 3 -- doorways aren't a part of any room, the color stays for this long
local SATURATION = 0.3 -- how much of the other colors is lost at full strength

ix.option.Add("areaColorsEnabled", ix.type.bool, true, {
	category = "Visual Effects"
})

ix.option.Add("areaColorsStrength", ix.type.number, 0.5, {
	category = "Visual Effects", min = 0, max = 1, decimals = 2
})

local current, target = {1, 1, 1}, {1, 1, 1}
local nextUpdate, lastKnown = 0, 0

local colorModify = {
	["$pp_colour_addr"] = 0,
	["$pp_colour_addg"] = 0,
	["$pp_colour_addb"] = 0,
	["$pp_colour_brightness"] = 0
}

-- How much of red, green and blue is left. Something white is as bright as before, only its color is different
local function GetFactors(color)
	local light = color.r * 0.299 + color.g * 0.587 + color.b * 0.114

	return {color.r / light, color.g / light, color.b / light}
end

-- The color for a name, false if it's known to have none and nil if it isn't known
function PLUGIN:GetNameColor(name)
	name = name:lower()

	for _, info in ipairs(self.colors) do
		if (name:find(info[1], 1, true)) then
			return info[2]
		end
	end
end

function PLUGIN:GetAreaColor(position)
	for id, area in pairs(ix.area.stored) do
		if (area.type == "area" and position:WithinAABox(area.startPosition, area.endPosition)) then
			local tint = area.properties.areaTint

			-- black would be nothing but darkness
			if (tint and tint.r + tint.g + tint.b > 0 and tint.r + tint.g + tint.b < 765) then
				return tint
			end

			local color = self:GetNameColor(id)

			if (color != nil) then
				return color
			end
		end
	end
end

-- The color of a position, false for the normal colors and nil if nothing is known about it
function PLUGIN:GetColor(position)
	local color = self:GetAreaColor(position)

	if (color != nil) then
		return color
	end

	local facility = ix.plugin.Get("maya_facility_map")
	local map = facility.map

	if (!map) then
		facility:LoadMap()
		return
	end

	local floor = facility:GetFloor(map.floors, position.z)
	local room = facility:FindRoom(floor, position.x, position.y)
	if (!room) then return end

	if (room.bOutside) then
		return false
	end

	if (room.name) then
		return self:GetNameColor(room.name) or false
	end

	-- the whole factory is one place, the rooms without a name on the other floors are corridors
	if (map.floors[floor].name:lower():find("factory", 1, true)) then
		return self:GetNameColor("factory")
	end

	if (self.namedMap != map) then
		self.namedMap = map
		self.bNamed = false

		for _, other in ipairs(map.rooms) do
			self.bNamed = self.bNamed or other.name != nil
		end
	end

	return (self.bNamed or room.bCorridor) and self.corridorColor or false
end

-- Making the map takes a while the first time, in the character menu nobody notices
function PLUGIN:InitPostEntity()
	if (ix.config.Get("areaColorsEnabled", true) and ix.option.Get("areaColorsEnabled", true)) then
		ix.plugin.Get("maya_facility_map"):LoadMap()
	end
end

-- before the pixelation, so the colors get pixels like everything else
function PLUGIN:PrePixelationEffect()
	if (!ix.config.Get("areaColorsEnabled", true) or !ix.option.Get("areaColorsEnabled", true)) then return end

	local client = LocalPlayer()
	if (!client:GetCharacter()) then return end

	if (nextUpdate < RealTime()) then
		nextUpdate = RealTime() + UPDATE_TIME

		-- above the feet, those can be exactly on the border of two floors
		local color = self:GetColor(client:GetPos() + Vector(0, 0, 8))

		if (color != nil) then
			lastKnown = RealTime()
			target = color and GetFactors(color) or {1, 1, 1}
		elseif (lastKnown + UNKNOWN_TIME < RealTime()) then
			target = {1, 1, 1}
		end
	end

	local fraction = 1 - math.exp(-FADE_SPEED * RealFrameTime())
	local difference = 0

	for i = 1, 3 do
		current[i] = Lerp(fraction, current[i], target[i])
		difference = math.max(difference, math.abs(current[i] - 1))
	end

	local strength = ix.option.Get("areaColorsStrength", 0.5)

	if (difference * strength < 0.01) then return end

	local red = Lerp(strength, 1, current[1])
	local green = Lerp(strength, 1, current[2])
	local blue = Lerp(strength, 1, current[3])

	-- colors can only be boosted, so all of them are lowered to the weakest one before that
	local lowest = math.min(red, green, blue)

	colorModify["$pp_colour_contrast"] = lowest
	colorModify["$pp_colour_mulr"] = red / lowest - 1
	colorModify["$pp_colour_mulg"] = green / lowest - 1
	colorModify["$pp_colour_mulb"] = blue / lowest - 1
	colorModify["$pp_colour_colour"] = 1 - math.min(difference, 1) * strength * SATURATION

	DrawColorModify(colorModify)
end
