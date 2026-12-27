
PLUGIN.name = "Sleep system"
PLUGIN.author = "Maya"
PLUGIN.description = "Adds sleeping."
PLUGIN.license = [[meow]]

--[[
	Tiredness goes up while awake and down while lying down with /CharFallOver.
	The slowdown and screen effects are health statuses (tired, very_tired, exhausted) of the advanced
	healing system, without that plugin people only get the messages and pass out.

	DESIGN GUESS marks numbers and rules that were picked for the first version, change them freely.
]]

ix.config.Add("sleepSystemEnabled", false, "Enable the sleep system", nil, {
	category = "Sleeping System"
})

ix.config.Add("sleepSystemMaxSleepiness", 75, "Max sleepiness (in minutes)", nil, {
	data = {min = 10, max = 180},
	category = "Sleeping System"
})

ix.config.Add("sleepSystemSleepy", 45, "Amount of minutes of not sleeping thats considered sleepy", nil, {
	data = {min = 10, max = 180},
	category = "Sleeping System"
})

ix.config.Add("sleepSystemVerySleepy", 60, "Amount of minutes of not sleeping thats considered very sleepy", nil, {
	data = {min = 10, max = 180},
	category = "Sleeping System"
})

ix.config.Add("sleepSystemTooSleepy", 75, "Amount of minutes of not sleeping thats considered too sleepy to stay awake", nil, {
	data = {min = 10, max = 180},
	category = "Sleeping System"
})

ix.config.Add("sleepSystemFrequency", 1, "How frequently sleepiness increases in seconds (higher means SLOWER sleepiness gain)", nil, {
	data = {min = 0.1, max = 10, decimals = 1},
	category = "Sleeping System"
})

-- DESIGN GUESS: half speed, so 90 minutes until they get sleepy
ix.config.Add("sleepSystemReplikaRate", 0.5, "How fast Replikas get tired compared to Gestalts (0.5 is half as fast, 0 means never)", nil, {
	data = {min = 0, max = 2, decimals = 2},
	category = "Sleeping System"
})

-- DESIGN GUESS: 5 minutes on the floor for a full rest
ix.config.Add("sleepSystemRecoverTime", 5, "Minutes of sleeping it takes to go from max sleepiness to fully rested", nil, {
	data = {min = 1, max = 60},
	category = "Sleeping System"
})

-- DESIGN GUESS: passing out for 30 seconds, about every 4 minutes
ix.config.Add("sleepSystemPassOut", true, "Whether people who are too sleepy to stay awake pass out now and then", nil, {
	category = "Sleeping System"
})

ix.config.Add("sleepSystemPassOutInterval", 4, "Minutes between passing out while too sleepy (roughly, it's a bit random)", nil, {
	data = {min = 1, max = 60},
	category = "Sleeping System"
})

ix.config.Add("sleepSystemPassOutTime", 30, "Seconds someone stays down after passing out", nil, {
	data = {min = 5, max = 300},
	category = "Sleeping System"
})

local player_meta = FindMetaTable("Player")

-- same rule as hunger, unsorted and gamemaster characters are off by default
local function isSleepEnabled(character)
	if !character then return false end

	local stored = character:GetData("sleepEnabled")
	if stored != nil then return stored end

	local faction = character:GetFaction()
	return faction != FACTION_UNSORTED and faction != FACTION_GAMEMASTER
end

function player_meta:IsSleepEnabled()
	return isSleepEnabled(self:GetCharacter())
end

-- helix calls this too, keep it even if it's not used here
function player_meta:GetMaxSleepiness()
	return ix.config.Get("sleepSystemMaxSleepiness", 75) * 60
end

if SERVER then
	util.AddNetworkString("update_sleepiness")

	local SLEEP_MESSAGES = {
		"You are getting sleepy... Lie down with /CharFallOver to rest.",
		"You are getting very sleepy...",
		"You are too sleepy to stay awake..."
	}

	-- see sh_config.lua of the advanced healing system for what they do
	local SLEEP_STATUSES = {"tired", "very_tired", "exhausted"}

	-- 0 is rested, 3 is the worst
	local function getTier(client)
		-- the max can be set lower than the last stage, being at the max always counts as it
		local tooSleepy = math.min(ix.config.Get("sleepSystemTooSleepy", 75) * 60, client:GetMaxSleepiness())

		if client.tiredness >= tooSleepy then return 3 end
		if client.tiredness >= ix.config.Get("sleepSystemVerySleepy", 60) * 60 then return 2 end
		if client.tiredness >= ix.config.Get("sleepSystemSleepy", 45) * 60 then return 1 end
		return 0
	end

	local function getNextPassOut()
		return CurTime() + ix.config.Get("sleepSystemPassOutInterval", 4) * 60 * math.Rand(0.75, 1.25)
	end

	-- keeps the health status in step with how tired they are, tier 0 clears all of them
	local function updateStatus(client, tier)
		if !client.GiveHealthStatus or !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

		for i, statusName in ipairs(SLEEP_STATUSES) do
			local hasStatus = client:GetHealthStatusByName(statusName) != nil

			if i == tier and !hasStatus then
				client:GiveHealthStatus(statusName)
			elseif i != tier and hasStatus then
				client:RemoveHealthStatus(statusName)
			end
		end
	end

	function player_meta:SyncSleepiness()
		net.Start("update_sleepiness")
			net.WriteUInt(math.Round(self.tiredness or 0), 16)
			net.WriteBool(self:IsSleepEnabled())
		net.Send(self)
	end

	-- amount is in seconds and gets taken away, like AddHunger makes you less hungry
	function player_meta:AddSleepiness(amount)
		self.tiredness = math.Clamp((self.tiredness or 0) - amount, 0, self:GetMaxSleepiness())
		self:SyncSleepiness()
	end

	-- lying down with /CharFallOver (or being knocked out) counts as sleeping, used by the healing system
	function player_meta:IsSleeping()
		return IsValid(self.ixRagdoll)
	end

	local function canPassOut(client)
		-- staff can make people immune with /CharHealthImmunity
		if client.KAHS_IsImmune and client:KAHS_IsImmune() then return false end

		return !client:InVehicle() and client:GetMoveType() != MOVETYPE_NOCLIP
	end

	local function handleClient(client)
		client.tiredness = client.tiredness or 0

		-- being downed isn't restful, but it doesn't tire them out either
		if client.kahsDowned then return end

		local sleeping = client:IsSleeping()

		if sleeping then
			local wasTired = client.tiredness > 0

			client:AddSleepiness(client:GetMaxSleepiness() / (ix.config.Get("sleepSystemRecoverTime", 5) * 60))
			client.nextPassOut = nil

			if wasTired and client.tiredness <= 0 then
				client:PrintMessage(HUD_PRINTTALK, "You feel well rested. Get up with /CharGetUp.")
			end
		else
			local rate = client:IsReplika() and ix.config.Get("sleepSystemReplikaRate", 0.5) or 1

			client:AddSleepiness(-rate / ix.config.Get("sleepSystemFrequency", 1))
		end

		local tier = getTier(client)

		if tier > (client.sleepTier or 0) then
			client:PrintMessage(HUD_PRINTTALK, SLEEP_MESSAGES[tier])
		end
		client.sleepTier = tier

		updateStatus(client, tier)

		if tier < 3 or sleeping or !ix.config.Get("sleepSystemPassOut", true) then
			client.nextPassOut = nil
			return
		end

		client.nextPassOut = client.nextPassOut or getNextPassOut()

		if client.nextPassOut < CurTime() and canPassOut(client) then
			client.nextPassOut = nil
			client:PrintMessage(HUD_PRINTTALK, "You can't keep your eyes open anymore...")
			client:SetRagdolled(true, ix.config.Get("sleepSystemPassOutTime", 30))
		end
	end

	function HandleSleepiness()
		if !ix.config.Get("sleepSystemEnabled", false) then return end

		for k,v in pairs(player.GetAll()) do
			if IsValid(v) and v:Alive() and v:GetCharacter() then
				if v:Team() != TEAM_SPECTATOR and v:Team() != FACTION_STAFF and v:Team() != FACTION_ADMIN and v:IsSleepEnabled() then
					handleClient(v)
				else
					updateStatus(v, 0)
				end
			end
		end
	end
	timer.Create("HandleSleepiness", 1, 0, HandleSleepiness)

	-- helix has its own "sleepiness" on the player and character, but starts everyone at the max and saves
	-- that even while this system is off, so this one keeps its own value
	function PLUGIN:PlayerLoadedCharacter(client, character, lastCharacter)
		client.tiredness = character:GetData("tiredness", 0)
		-- so they hear about it again if they were already sleepy
		client.sleepTier = 0
		client.nextPassOut = nil
		client:SyncSleepiness()
	end

	function PLUGIN:CharacterPreSave(character)
		local client = character:GetPlayer()
		if !IsValid(client) or client:GetCharacter() != character or client.tiredness == nil then return end

		character:SetData("tiredness", math.Round(client.tiredness), true)
	end

	-- DESIGN GUESS: they respawn rested, like the health statuses and warmth reset
	function PLUGIN:PlayerDeath(client)
		client.tiredness = 0
		client.sleepTier = 0
		client.nextPassOut = nil
		client:SyncSleepiness()
	end
end

if CLIENT then
	our_sleepiness = 0
	our_sleepEnabled = true

	net.Receive("update_sleepiness", function(len)
		our_sleepiness = net.ReadUInt(16)
		our_sleepEnabled = net.ReadBool()
	end)

	-- fills up the more tired you are, returning false hides the bar
	ix.bar.Add(function()
		if !ix.config.Get("sleepSystemEnabled", false) or !our_sleepEnabled then return false end
		return math.Clamp(our_sleepiness / LocalPlayer():GetMaxSleepiness(), 0, 1)
	end, Color(230, 230, 230), 6, "sleepiness")
end

ix.command.Add("CharToggleSleep", {
	description = "Toggle whether a character's tiredness is tracked.",
	adminOnly = true,
	arguments = {ix.type.character},
	OnRun = function(self, client, character)
		local enabled = !isSleepEnabled(character)
		local status = enabled and "enabled" or "disabled"
		character:SetData("sleepEnabled", enabled)

		local target = character:GetPlayer()
		if IsValid(target) then
			target.nextPassOut = nil
			target:SyncSleepiness()
			target:Notify("Your tiredness has been " .. status .. ".")
		end

		return "Tiredness tracking " .. status .. " for " .. character:GetName() .. "."
	end
})
