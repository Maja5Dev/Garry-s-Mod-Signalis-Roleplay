local PLUGIN = PLUGIN

util.AddNetworkString("ixHorrorEvent")

-- staff in observer don't count
local function isAround(client)
	return client:Alive() and client:GetCharacter() != nil and client:GetMoveType() != MOVETYPE_NOCLIP
end

local function getPeople()
	local people = {}

	for _, client in ipairs(player.GetAll()) do
		if isAround(client) then
			table.insert(people, client)
		end
	end

	return people
end

-- center: who it happens around, a random person if there is none
function PLUGIN:StartEvent(name, center)
	local people = getPeople()
	center = center or people[math.random(#people)]
	if !IsValid(center) then return end

	net.Start("ixHorrorEvent")
		net.WriteString(name)
		net.WriteVector(center:EyePos())
		-- so it looks and sounds the same for everyone
		net.WriteUInt(math.random(0, 65535), 16)
	net.Broadcast()

	local cost = self.events[name].sanity * ix.config.Get("horrorSanity", 4)
	if cost <= 0 then return end

	for _, client in ipairs(people) do
		-- only the ones close enough hear the pipes
		if client.AddSanity and (name != "pipes" or client:GetPos():DistToSqr(center:GetPos()) < 800 * 800) then
			client:AddSanity(-cost)
		end
	end
end

local function pickEvent()
	local total = 0

	for name, event in pairs(PLUGIN.events) do
		if name != PLUGIN.lastEvent then
			total = total + event.weight
		end
	end

	local roll = math.Rand(0, total)

	for name, event in pairs(PLUGIN.events) do
		if name == PLUGIN.lastEvent then continue end

		roll = roll - event.weight

		if roll <= 0 and event.weight > 0 then
			return name
		end
	end
end

local function getNextEvent()
	local min, max = ix.config.Get("horrorMinDelay", 10), ix.config.Get("horrorMaxDelay", 25)

	return CurTime() + math.Rand(min, math.max(min, max)) * 60
end

timer.Create("ixHorror", 5, 0, function()
	if !ix.config.Get("horrorEvents", true) then
		PLUGIN.nextEvent = nil
		return
	end

	PLUGIN.nextEvent = PLUGIN.nextEvent or getNextEvent()

	if PLUGIN.nextEvent < CurTime() then
		PLUGIN.nextEvent = getNextEvent()

		local name = pickEvent()

		if name and #getPeople() > 0 then
			PLUGIN.lastEvent = name
			PLUGIN:StartEvent(name)
		end
	end
end)
