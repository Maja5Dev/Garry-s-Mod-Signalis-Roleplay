local PLUGIN = PLUGIN

PLUGIN.name = "Soundproof Areas"
PLUGIN.author = "Maya"
PLUGIN.description = "Areas made with /AreaEdit can be soundproof, so nobody can listen through the walls."

ix.lang.AddTable("english", {
	soundproof = "Soundproof",
	cmdAreaSoundproof = "Turns soundproofing on or off for the area you are standing in.",
	soundproofOn = "\"%s\" is now soundproof.",
	soundproofOff = "\"%s\" is no longer soundproof.",
	soundproofNoArea = "You are not standing in an area, make one with /AreaEdit first."
})

ix.config.Add("soundproofYells", true, "Whether yells and far actions can be heard through the walls of soundproof areas.", nil, {
	category = "chat"
})
ix.config.Add("soundproofScreams", true, "Whether screams can be heard through the walls of soundproof areas.", nil, {
	category = "chat"
})

-- Chat types that stay inside, or the config that lets them through. Everything else ignores the walls, like OOC, telepathy,
-- announcements and what is received over a radio
PLUGIN.chatTypes = {
	ic = true,
	w = true,
	me = true,
	mec = true,
	it = true,
	itclose = true,
	roll = true,
	rolld = true,
	radio_eavesdrop = true,
	radio_eavesdrop_whisper = true,
	radio_overhear = true,
	module_radio_eavesdrop = true,
	request_eavesdrop = true,

	y = "soundproofYells",
	radio_eavesdrop_yell = "soundproofYells",
	mefar = "soundproofYells",
	mefarfar = "soundproofYells",
	itfar = "soundproofYells",
	itfarfar = "soundproofYells",

	scream = "soundproofScreams"
}

function PLUGIN:SetupAreaProperties()
	ix.area.AddProperty("soundproof", ix.type.bool, false)
end

-- All soundproof areas someone is in, with their names as keys
function PLUGIN:GetSoundproofAreas(client)
	local position = client:GetPos() + client:OBBCenter()
	local areas = {}

	for id, area in pairs(ix.area.stored) do
		if (area.properties.soundproof and position:WithinAABox(area.startPosition, area.endPosition)) then
			areas[id] = area
		end
	end

	return areas
end

local function IsOverlapping(first, second)
	local min, max = first.startPosition, first.endPosition
	local min2, max2 = second.startPosition, second.endPosition

	return min.x < max2.x and max.x > min2.x
		and min.y < max2.y and max.y > min2.y
		and min.z < max2.z and max.z > min2.z
end

-- Whether there is a soundproof wall between two players. Areas that overlap are one room, for rooms that aren't a simple box
function PLUGIN:IsSeparated(first, second)
	if (first == second) then return false end

	local reached = self:GetSoundproofAreas(first)
	local targets = self:GetSoundproofAreas(second)

	if (table.IsEmpty(reached) and table.IsEmpty(targets)) then return false end
	if (table.IsEmpty(reached) or table.IsEmpty(targets)) then return true end

	local queue = {}

	for id, area in pairs(reached) do
		if (targets[id]) then return false end

		queue[#queue + 1] = area
	end

	while (#queue > 0) do
		local current = table.remove(queue)

		for id, area in pairs(ix.area.stored) do
			if (!area.properties.soundproof or reached[id] or !IsOverlapping(current, area)) then continue end
			if (targets[id]) then return false end

			reached[id] = area
			queue[#queue + 1] = area
		end
	end

	return true
end

-- Run for everyone who is close enough to hear a message
function PLUGIN:CanPlayerHearChat(speaker, listener, chatType)
	local rule = self.chatTypes[chatType]

	if (!rule or !IsValid(speaker) or (isstring(rule) and ix.config.Get(rule, true))) then return end

	if (self:IsSeparated(speaker, listener)) then
		return false
	end
end

ix.command.Add("AreaSoundproof", {
	description = "@cmdAreaSoundproof",
	adminOnly = true,
	OnRun = function(self, client)
		local position = client:GetPos() + client:OBBCenter()
		local name, smallest

		-- the smallest one, a room can be inside of a bigger area
		for id, area in pairs(ix.area.stored) do
			if (area.type != "area" or !position:WithinAABox(area.startPosition, area.endPosition)) then continue end

			local size = area.endPosition - area.startPosition
			local volume = size.x * size.y * size.z

			if (!smallest or volume < smallest) then
				name, smallest = id, volume
			end
		end

		if (!name) then
			return "@soundproofNoArea"
		end

		local area = ix.area.stored[name]
		local bSoundproof = !area.properties.soundproof

		area.properties.soundproof = bSoundproof

		-- replaces the old one, also for the clients
		ix.area.Create(name, area.type, area.startPosition, area.endPosition, area.bNoReplicate, area.properties)
		ix.log.Add(client, "areaSoundproof", name, bSoundproof)

		return bSoundproof and "@soundproofOn" or "@soundproofOff", name
	end
})

if (SERVER) then
	ix.log.AddType("areaSoundproof", function(client, name, bSoundproof)
		return string.format("%s made area \"%s\" %s.", client:Name(), name, bSoundproof and "soundproof" or "not soundproof")
	end)

	-- Voice chat has no yelling, so it always stays inside
	function PLUGIN:CanPlayerHearVoice(listener, speaker)
		if (self:IsSeparated(speaker, listener)) then
			return false
		end
	end

	-- Who can hear the sounds of someone talking, nothing when there are no walls in the way
	function PLUGIN:GetSoundFilter(speaker, chatType)
		local filter

		for _, listener in player.Iterator() do
			if (self:CanPlayerHearChat(speaker, listener, chatType) == false) then
				if (!filter) then
					filter = RecipientFilter()
					filter:AddPAS(speaker:EyePos())
				end

				filter:RemovePlayer(listener)
			end
		end

		return filter
	end
else
	-- Shows which areas are soundproof while editing them, below the name and type
	function PLUGIN:HUDPaint()
		if (!ix.area.bEditing) then return end

		for _, area in pairs(ix.area.stored) do
			if (!area.properties.soundproof) then continue end

			local screen = LerpVector(0.5, area.startPosition, area.endPosition):ToScreen()

			if (screen.visible) then
				draw.SimpleText("(" .. L("soundproof") .. ")", "BudgetLabel", screen.x, screen.y + 28, color_white,
					TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
	end
end
