local PLUGIN = PLUGIN

PLUGIN.name = "Horror"
PLUGIN.author = "Maya"
PLUGIN.description = "Rare events that everyone in the facility notices at the same time, and quiet noises in between. Staff can start them by hand."
PLUGIN.license = [[meow]]

-- weight: how likely it is compared to the others, 0 only happens with /HorrorEvent
-- sanity: how much of the "horrorSanity" config it costs the people who notice it
PLUGIN.events = {
	-- something screams or growls far away
	distant = {weight = 5, sanity = 0.5},
	-- something heavy crawls through the pipes over someone's head
	pipes = {weight = 4, sanity = 0.5},
	-- the lights almost go out
	powerdip = {weight = 4, sanity = 0},
	-- a numbers station on the speakers
	speakers = {weight = 3, sanity = 0.5},
	-- all sounds go dull for a while
	silence = {weight = 2, sanity = 0.5},
	-- a wave of bioresonance goes through the whole facility
	resonance = {weight = 1, sanity = 1}
}

ix.config.Add("horrorEvents", true, "Whether horror events happen on their own", nil, {
	category = "Horror"
})
ix.config.Add("horrorMinDelay", 10, "Fewest minutes between two horror events", nil, {
	data = {min = 1, max = 240},
	category = "Horror"
})
ix.config.Add("horrorMaxDelay", 25, "Most minutes between two horror events", nil, {
	data = {min = 1, max = 240},
	category = "Horror"
})
ix.config.Add("horrorSanity", 4, "Most sanity a horror event can cost", nil, {
	data = {min = 0, max = 50},
	category = "Horror"
})

ix.option.Add("horrorAmbience", ix.type.bool, true, {
	category = "Visual Effects"
})

function PLUGIN:GetEventNames()
	local names = table.GetKeys(self.events)
	table.sort(names)

	return names
end

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")

ix.command.Add("HorrorEvent", {
	description = "@cmdHorrorEvent",
	adminOnly = true,
	arguments = {ix.type.string},
	suggestions = {function()
		local result = {}

		for _, name in ipairs(PLUGIN:GetEventNames()) do
			result[#result + 1] = {text = name, value = name, description = ""}
		end

		return result
	end},
	OnRun = function(self, client, name)
		name = name:lower()

		if !PLUGIN.events[name] then
			return "@horrorUnknown", table.concat(PLUGIN:GetEventNames(), ", ")
		end

		-- the ones that have a place happen around whoever started it
		PLUGIN:StartEvent(name, client)

		return "@horrorStarted", name
	end
})
