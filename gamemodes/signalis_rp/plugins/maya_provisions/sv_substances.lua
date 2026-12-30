local PLUGIN = PLUGIN

-- what comes due when the stimulant wears off
local CRASH_TIREDNESS = 25 * 60
local CRASH_HUNGER = 40
local CRASH_THIRST = 50

local ECHO_SANITY = 25
local ECHO_SICKNESS = 10

-- they aren't tired while the stimulant works, this only holds it back
local RUSH_TICK = 10
local RUSH_REST = 15

-- ran by the healing system when a status with "leaves" is over
function PLUGIN:HealthStatusWoreOff(client, statusName, newStatus)
	if newStatus == "stimulant_crash" then
		if client.AddSleepiness and ix.config.Get("sleepSystemEnabled", false) then
			client:AddSleepiness(-CRASH_TIREDNESS)
		end

		if client.AddHunger and ix.config.Get("hungerThirstSystemEnabled", true) then
			-- positive amounts make them hungrier and thirstier
			client:AddHunger(CRASH_HUNGER)
			client:AddThirst(CRASH_THIRST)
		end
	elseif newStatus == "resonance_echo" then
		if client.AddSanity then
			client:AddSanity(-ECHO_SANITY)
		end

		client:KAHS_SetStatusLevel("bioresonant_sickness", client:KAHS_GetStatusLevel("bioresonant_sickness") + ECHO_SICKNESS)

		-- the voices of the sanity plugin
		if ix.config.Get("sanityHallucinations", true) and ix.config.Get("sanityTransmissions", true)
		and util.NetworkStringToID("ixSanityTransmission") != 0 then
			net.Start("ixSanityTransmission")
				net.WriteFloat(0.6)
			net.Send(client)
		end
	end
end

timer.Create("ixStimulantThink", RUSH_TICK, 0, function()
	if !ix.config.Get("sleepSystemEnabled", false) then return end

	for _, client in ipairs(player.GetAll()) do
		if client:Alive() and client.AddSleepiness and client.GetHealthStatusByName and client:GetHealthStatusByName("stimulant_rush") then
			client:AddSleepiness(RUSH_REST)
		end
	end
end)
