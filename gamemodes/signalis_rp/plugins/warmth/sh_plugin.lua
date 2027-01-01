
local PLUGIN = PLUGIN

PLUGIN.name = "Warmth"
PLUGIN.description = "Adds a warmth dependency for characters."
PLUGIN.author = "`impulse, Maya"
PLUGIN.warmthEntityDistance = 128 -- how close you need to be to the entity to start gaining warmth
PLUGIN.warmthEntities = { -- list of entities that provide warmth
	["stormfox_campfire"] = true,
	["env_fire"] = true
}
PLUGIN.windChill = 10 -- how many degrees colder the strongest wind of Nimbus feels

-- Nimbus has one average temperature for all weathers, this is how much warmer or colder some of ours are
PLUGIN.weatherTemperature = {
	sig_blizzard = -6,
	sig_vineta = 42,
	sig_heimat = 40
}

ix.config.Add("warmthEnabled", true, "Whether or not the warmth system is enabled.", function(oldValue, newValue)
	if (newValue) then
		hook.Run("WarmthEnabled")
	else
		hook.Run("WarmthDisabled")
	end
end, {category = "warmth"})

-- the climate of Leng, only used without Nimbus. We'll default to stormfox's temperature settings if the server has it installed
if (!StormFox) then
	ix.config.Add("warmthTemp", -28, "The average temperature outside in celsius, if there is no weather addon like Nimbus.", nil, {
		data = {min = -100, max = 40, decimals = 1},
		category = "warmth"
	})

	ix.config.Add("warmthTempSwing", 6, "How many degrees warmer the afternoon and colder the night is than warmthTemp.", nil, {
		data = {min = 0, max = 40, decimals = 1},
		category = "warmth"
	})
end

ix.config.Add("warmthDamage", 1, "How much damage to take per tick when at 0 warmth. Stops at 5 health unless warmthKill is on.", nil, {
	data = {min = 0, max = 100},
	category = "warmth"
})

ix.config.Add("warmthMinTemp", 10, "The minimum temperature in celsius before you start to lose warmth without warm clothes. Clothes lower it.", nil, {
	data = {min = -40, max = 40, decimals = 1},
	category = "warmth"
})

ix.config.Add("warmthRecoverScale", 2, "How much warmth you regain by being indoors. This is a multiplier of warmthLossTime.", nil, {
	data = {min = 0.01, max = 10, decimals = 2},
	category = "warmth"
})

ix.config.Add("warmthFireScale", 4, "How much warmth you regain by being near an entity that produces warmth (i.e a fire).", nil, {
	data = {min = 0.01, max = 10, decimals = 2},
	category = "warmth"
})

ix.config.Add("warmthLossTime", 10, "How many minutes it takes for a player to lose all their warmth when it's 40 degrees too cold for their clothes. Less cold takes longer.", nil, {
	data = {min = 0.1, max = 1440, decimals = 1},
	category = "warmth"
})

ix.config.Add("warmthTickTime", 5, "How many seconds to wait before calculating each player's warmth. You should usually leave this as the default.", function(oldValue, newValue)
	if (SERVER) then
		PLUGIN:SetupAllTimers()
	end
end, {data = {min = 1, max = 60}, category = "warmth"})

ix.config.Add("warmthKill", false, "Whether or not to kill characters if they reach zero warmth.", nil, {
	category = "warmth"
})

ix.char.RegisterVar("warmth", {
	field = "warmth",
	fieldType = ix.type.number,
	default = 100,
	isLocal = true,
	bNoDisplay = true
})

function PLUGIN:InitializedConfig()
	if (ix.config.Get("warmthEnabled")) then
		hook.Run("WarmthEnabled")
	else
		hook.Run("WarmthDisabled")
	end
end

-- how cold it feels outside in celsius, with the wind
function PLUGIN:GetTemperature()
	-- it turns itself off when there's another weather addon
	if (Nimbus and Nimbus.GetTemperature and !Nimbus.Off()) then
		local weather = Nimbus.Weather()
		local from = self.weatherTemperature[weather.from] or 0
		local to = self.weatherTemperature[weather.to] or 0

		return Nimbus.GetTemperature() + Lerp(weather.turned, from, to) - weather.wind * self.windChill
	end

	if (StormFox) then
		return StormFox.GetTemperature()
	end

	-- warmest at 15:00 and coldest at 3:00 of the in-game time, like in Nimbus
	local date = ix.date.Get()
	local hour = date:gethours() + date:getminutes() / 60

	return ix.config.Get("warmthTemp", -28) + math.cos((hour - 15) / 12 * math.pi) * ix.config.Get("warmthTempSwing", 6)
end

local SKY_DISTANCE = 32768
local SKY_UP = Vector(0, 0, SKY_DISTANCE)
local SKY_SIDES = {} -- all around them, halfway between the horizon and straight up
local SKY_SIDES_NEEDED = 4 -- how many of the sides have to see the sky when something is right above them

for i = 1, 8 do
	local angle = math.rad(i * 45)

	SKY_SIDES[i] = Vector(math.cos(angle) * SKY_DISTANCE, math.sin(angle) * SKY_DISTANCE, SKY_DISTANCE)
end

-- Whether they're outside, by looking for the skybox. Seeing it straight up is enough. Below a tree, a lamp or a small roof
-- most of the sides still see it, while an open door or a hole in a wall only shows it on one side.
function PLUGIN:PlayerIsOutside(client)
	local start = client:EyePos()
	local filter = {client, client.ixRagdoll} -- their own body isn't a roof

	-- glass stops these too, so windows and skylights don't count
	local function SeesSky(direction)
		return util.TraceLine({
			start = start,
			endpos = start + direction,
			mask = MASK_SHOT,
			filter = filter
		}).HitSky
	end

	if (SeesSky(SKY_UP)) then
		return true
	end

	local count = 0

	for _, direction in ipairs(SKY_SIDES) do
		if (SeesSky(direction)) then
			count = count + 1

			if (count >= SKY_SIDES_NEEDED) then
				return true
			end
		end
	end

	return false
end

function PLUGIN:PlayerIsInside(client)
	return !self:PlayerIsOutside(client)
end

ix.util.Include("sv_clothes.lua")
ix.util.Include("sv_hooks.lua")
ix.util.Include("cl_hooks.lua")
