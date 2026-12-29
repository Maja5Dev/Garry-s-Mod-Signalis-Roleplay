local PLUGIN = PLUGIN

-- The level of the "panic" health status is the panic, so medicine works on it like on every other status.
-- See SH_KAHS_HEALTH_STATUSES in the healing system for what it does.

local SHOT_RANGE = 900
local SHOT_PANIC = 2.5 -- right next to it, less further away
local OWN_SHOT_PANIC = 0.5
local DEATH_RANGE = 900
local DEATH_PANIC = 35
local CORPSE_RANGE = 250
local CORPSE_PANIC = 20
local FRIEND_RANGE = 250
local CALM_DELAY = 6 -- seconds of quiet until it goes down

local plymeta = FindMetaTable("Player")

local function isActive()
	return plymeta.KAHS_SetStatusLevel != nil and ix.config.Get("AdvancedHealingSystemEnabled", true) and ix.config.Get("panicEnabled", true)
end

-- negative calms them down
function plymeta:AddPanic(amount)
	if amount == 0 or !isActive() or !self:Alive() or !self:GetCharacter() then return end

	local level = self:KAHS_GetStatusLevel("panic")

	if amount > 0 then
		-- staff flying around
		if self:GetMoveType() == MOVETYPE_NOCLIP and !self:InVehicle() then return end

		amount = amount * ix.config.Get("panicMultiplier", 1)

		-- strong minds and trained soldiers take more
		if self.GetMentalStrength then
			amount = amount / self:GetMentalStrength()
		end

		amount = amount * (1 - math.Clamp(self:GetCharacter():GetAttribute("weapon", 0), 0, 6) * 0.1)

		self.ixPanicCalm = CurTime() + CALM_DELAY
	elseif level <= 0 then
		return
	end

	self:KAHS_SetStatusLevel("panic", level + amount)
end

function PLUGIN:PlayerFiredShots(shooter, weapon, shots)
	local item = weapon.ixItem

	-- the charge of a stun baton is ammo too
	if item and item.weaponCategory == "melee" then return end

	for _, client in ipairs(player.GetAll()) do
		if client == shooter then
			client:AddPanic(OWN_SHOT_PANIC * shots)
			continue
		end

		local distance = client:GetPos():Distance(shooter:GetPos())

		if distance < SHOT_RANGE then
			client:AddPanic(SHOT_PANIC * shots * (1 - distance / SHOT_RANGE))
		end
	end
end

function PLUGIN:PostEntityTakeDamage(client, dmginfo, bTook)
	-- bleeding isn't sudden enough
	if !bTook or !client:IsPlayer() or client.kahsStatusDamage or dmginfo:GetDamage() <= 0 then return end

	client:AddPanic(3 + math.min(dmginfo:GetDamage() * 0.6, 25))
end

function PLUGIN:PlayerDeath(victim)
	for _, client in ipairs(player.GetAll()) do
		if client != victim and client:GetPos():DistToSqr(victim:GetPos()) < DEATH_RANGE * DEATH_RANGE
		and client:VisibleVec(victim:WorldSpaceCenter()) then
			client:AddPanic(DEATH_PANIC)

			-- they saw it happen, finding the body isn't news
			client.ixPanicSawDeath = CurTime()
		end
	end
end

-- everyone only gets scared by the same corpse once
local function checkCorpses(client)
	local corpses = ix.plugin.Get("persistent_corpses")
	if !corpses or !corpses.corpses then return end

	for _, corpse in ipairs(corpses.corpses) do
		if !IsValid(corpse) then continue end

		corpse.ixPanicSeen = corpse.ixPanicSeen or {}

		if !corpse.ixPanicSeen[client] and corpse:GetPos():DistToSqr(client:GetPos()) < CORPSE_RANGE * CORPSE_RANGE
		and client:IsLineOfSightClear(corpse) then
			corpse.ixPanicSeen[client] = true

			if (client.ixPanicSawDeath or 0) < CurTime() - 10 then
				client:AddPanic(CORPSE_PANIC)
			end
		end
	end
end

local function hasCalmFriend(client)
	for _, other in ipairs(player.GetAll()) do
		if other != client and other:Alive() and other:GetCharacter() and !IsValid(other.ixRagdoll) and !other:GetNoDraw()
		and other:KAHS_GetStatusLevel("panic") < 30
		and other:GetPos():DistToSqr(client:GetPos()) < FRIEND_RANGE * FRIEND_RANGE then
			return true
		end
	end

	return false
end

timer.Create("ixPanicThink", 1, 0, function()
	if !plymeta.KAHS_SetStatusLevel then return end

	local bActive = isActive()

	for _, client in ipairs(player.GetAll()) do
		if !client:Alive() or !client:GetCharacter() then continue end

		if bActive then
			checkCorpses(client)
		end

		local level = client:KAHS_GetStatusLevel("panic")
		if level <= 0 then continue end

		if !bActive then
			client:RemoveHealthStatus("panic")
			continue
		end

		if (client.ixPanicCalm or 0) > CurTime() then continue end

		local calm = ix.config.Get("panicCalmRate", 1.5)

		if hasCalmFriend(client) then
			calm = calm * 1.6
		end

		-- the mind is already on edge
		if client.GetSanity and (client:GetSanity() or 100) < 30 then
			calm = calm * 0.5
		end

		client:AddPanic(-calm)
	end
end)
