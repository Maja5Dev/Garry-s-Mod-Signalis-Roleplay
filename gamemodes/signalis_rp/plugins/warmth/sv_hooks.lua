
local PLUGIN = PLUGIN

local CHILLED_WARMTH = 50 -- below this they shiver
local FREEZING_WARMTH = 25 -- below this they slowly lose health, both are statuses of the advanced healing system
local FULL_LOSS_DEGREES = 40 -- how much too cold it has to be to lose warmth at the speed of warmthLossTime

function PLUGIN:SetupTimer(client, character)
	local steamID = client:SteamID64()

	timer.Create("ixWarmth" .. steamID, ix.config.Get("warmthTickTime", 5), 0, function()
		if (IsValid(client) and character) then
			self:WarmthTick(client, character, ix.config.Get("warmthTickTime", 5))
		else
			timer.Remove("ixWarmth" .. steamID)
		end
	end)
end

function PLUGIN:SetupAllTimers()
	for _, v in ipairs(player.GetAll()) do
		local character = v:GetCharacter()

		if (character) then
			self:SetupTimer(v, character)
		end
	end
end

function PLUGIN:RemoveAllTimers()
	for _, v in ipairs(player.GetAll()) do
		timer.Remove("ixWarmth" .. v:SteamID64())
	end
end

function PLUGIN:WarmthEnabled()
	self:SetupAllTimers()
end

function PLUGIN:WarmthDisabled()
	self:RemoveAllTimers()
end

function PLUGIN:PlayerLoadedCharacter(client, character, lastCharacter)
	if (ix.config.Get("warmthEnabled", false)) then
		self:SetupTimer(client, character)
	end
end

function PLUGIN:PlayerDeath(client)
	local character = client:GetCharacter()

	if (character) then
		character:SetWarmth(100)
	end
end

-- How fast they get colder, negative when they warm up
function PLUGIN:GetLossScale(client)
	if (self:PlayerIsInside(client)) then
		-- the heating of the facility is broken, see the maintenance department
		return client.ixFacilityCold and 0 or -ix.config.Get("warmthRecoverScale", 2)
	end

	local tooCold = ix.config.Get("warmthMinTemp", 10) - self:GetInsulation(client) - self:GetTemperature()

	if (tooCold <= 0) then
		return -ix.config.Get("warmthRecoverScale", 2)
	end

	return math.min(tooCold / FULL_LOSS_DEGREES, 2)
end

-- Does nothing while the healing system is turned off
function PLUGIN:GiveColdStatus(client, warmth, bLosing, delta)
	if (warmth >= CHILLED_WARMTH or !client.GiveHealthStatus or !ix.config.Get("AdvancedHealingSystemEnabled", true)) then
		return
	end

	-- freezing takes health, so it stops as soon as they're somewhere warm
	local status = bLosing and warmth < FREEZING_WARMTH and "freezing" or "chilled"

	-- a bit longer than a tick, so it doesn't go away in between
	client:GiveHealthStatus(status, delta + 3, nil, nil, {"warmthReason"})
end

function PLUGIN:WarmthTick(client, character, delta)
	-- sitting in a vehicle counts as noclip too
	if (!client:Alive() or
		(client:GetMoveType() == MOVETYPE_NOCLIP and !client:InVehicle()) or
		hook.Run("ShouldTickWarmth", client) == false) then
		return
	end

	local scale = self:GetLossScale(client)

	-- check to see if the player is near any warmth-generating entities
	local entities = ents.FindInSphere(client:GetPos(), self.warmthEntityDistance)

	for _, v in ipairs(entities) do
		if (self.warmthEntities[v:GetClass()]) then
			scale = -ix.config.Get("warmthFireScale", 4)
			break
		end
	end

	-- update character warmth
	local health = client:Health()
	local warmth = character:GetWarmth()
	-- the config is in minutes, delta in seconds
	local loss = 100 * delta / (ix.config.Get("warmthLossTime", 10) * 60)
	local newWarmth = math.Clamp(warmth - scale * loss, 0, 100)

	if (newWarmth != warmth) then
		character:SetWarmth(newWarmth)
	end

	self:GiveColdStatus(client, newWarmth, scale > 0, delta)

	-- staff made them immune with /CharHealthImmunity
	if (client.KAHS_IsImmune and client:KAHS_IsImmune()) then return end

	if (newWarmth == 0 and scale > 0) then
		local damage = ix.config.Get("warmthDamage", 1)

		if (damage > 0 and health > 5) then
			-- damage the player if we've ran out of warmth
			client:SetHealth(math.max(5, client:Health() - damage))
		elseif (ix.config.Get("warmthKill", false)) then
			-- the healing system can down them instead
			if (client.KAHS_DownInsteadOfKill and client:KAHS_DownInsteadOfKill()) then
				return
			end

			-- kill the player if necessary
			client:NotifyLocalized("warmthDied")
			client:Kill()
		end
	end
end
