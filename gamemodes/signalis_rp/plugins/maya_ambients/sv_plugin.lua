local PLUGIN = PLUGIN

util.AddNetworkString("ixAmbient")

-- everyone this close to a sound hears the same one
local HEAR_RANGE = 1400

-- maps: names with commas between them, * stands for anything
function PLUGIN:IsMapInList(map, maps)
	map = map:lower()

	for _, name in ipairs(string.Explode(",", maps:lower())) do
		name = name:Trim()

		if name != "" and map:find("^" .. name:PatternSafe():gsub("%%%*", ".*") .. "$") then
			return true
		end
	end

	return false
end

-- staff in observer don't count
local function isAround(client)
	return client:Alive() and client:GetCharacter() != nil and client:GetMoveType() != MOVETYPE_NOCLIP
end

local function isIndoors(client)
	local start = client:EyePos()

	return !util.TraceLine({
		start = start,
		endpos = start + Vector(0, 0, 8192),
		mask = MASK_SOLID_BRUSHONLY
	}).HitSky
end

local function pickAmbient(bIndoors)
	local choices, total = {}, 0

	for name, ambient in pairs(PLUGIN.ambients) do
		if !ambient.where or (ambient.where == "indoors") == bIndoors then
			choices[#choices + 1] = name
			total = total + ambient.weight
		end
	end

	local roll = math.Rand(0, total)

	for _, name in ipairs(choices) do
		roll = roll - PLUGIN.ambients[name].weight

		if roll <= 0 then
			return name
		end
	end

	return choices[#choices]
end

local function getDirection()
	local direction = VectorRand()
	direction.z = math.abs(direction.z) * 0.6

	return direction:GetNormalized()
end

local function getPosition(client, place)
	local start = client:EyePos()

	if place == "far" then
		return start + getDirection() * math.Rand(500, 1100)
	end

	for _ = 1, 6 do
		local trace = util.TraceLine({
			start = start,
			endpos = start + getDirection() * 600,
			mask = MASK_SOLID_BRUSHONLY
		})

		-- not right in someone's ear
		if trace.Hit and !trace.HitSky and trace.Fraction > 0.15 then
			return trace.HitPos + trace.HitNormal * 8
		end
	end
end

local function getNextTime()
	local min, max = ix.config.Get("ambientsMinDelay", 35), ix.config.Get("ambientsMaxDelay", 110)

	return CurTime() + math.Rand(min, math.max(min, max))
end

function PLUGIN:PlayAmbient(client)
	local name = pickAmbient(isIndoors(client))
	local ambient = self.ambients[name]
	local position = getPosition(client, ambient.place)
	if !position then return end

	local index = math.random(#ambient.sounds)

	-- not the same one twice in a row
	if index == ambient.last then
		index = index % #ambient.sounds + 1
	end

	ambient.last = index

	local listeners = {}

	for _, listener in ipairs(player.GetAll()) do
		if listener:EyePos():DistToSqr(position) < HEAR_RANGE * HEAR_RANGE then
			listeners[#listeners + 1] = listener
			-- so a group of people doesn't hear more of them than someone alone
			listener.ixNextAmbient = getNextTime()
		end
	end

	net.Start("ixAmbient")
		net.WriteString(name)
		net.WriteUInt(index, 8)
		net.WriteVector(position)
		net.WriteUInt(math.random(ambient.pitch[1], ambient.pitch[2]), 8)
		net.WriteFloat(math.Rand(ambient.volume[1], ambient.volume[2]))
	net.Send(listeners)
end

timer.Create("ixAmbients", 1, 0, function()
	if !ix.config.Get("ambientsEnabled", true) or !PLUGIN:IsMapInList(game.GetMap(), ix.config.Get("ambientsMaps", "")) then return end

	for _, client in ipairs(player.GetAll()) do
		if !isAround(client) or (client.ixNextAmbient or 0) > CurTime() then continue end

		-- nothing right after joining
		local bFirst = !client.ixNextAmbient
		client.ixNextAmbient = getNextTime()

		if !bFirst then
			PLUGIN:PlayAmbient(client)
		end
	end
end)
