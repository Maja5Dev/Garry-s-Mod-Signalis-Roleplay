-- same as SF_LIGHT_START_OFF. The engine keeps it up to date when a light is turned on or off
local LIGHT_OFF = 1

-- Clients can't see the light entities, so they're told the names of the ones that are off. Lights without a name can't be
-- turned off, the engine removes them when the map loads.
local function updateDarkLamps()
	local dark = {}

	for _, class in ipairs({"light", "light_spot"}) do
		for _, light in ipairs(ents.FindByClass(class)) do
			if light:HasSpawnFlags(LIGHT_OFF) then
				dark[light:GetName()] = true
			end
		end
	end

	local old = GetNetVar("darkLamps", {})

	-- a new table always counts as a change, so only send it when it's needed
	for name in pairs(dark) do
		if !old[name] then
			SetNetVar("darkLamps", dark)
			return
		end
	end

	for name in pairs(old) do
		if !dark[name] then
			SetNetVar("darkLamps", dark)
			return
		end
	end
end

timer.Create("ixGraphicsDarkLamps", 1, 0, updateDarkLamps)
