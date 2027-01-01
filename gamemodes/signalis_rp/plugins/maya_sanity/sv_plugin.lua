local PLUGIN = PLUGIN

util.AddNetworkString("ixSanityFaint")
util.AddNetworkString("ixSanityTackle")
util.AddNetworkString("ixSanityTransmission")

local plymeta = FindMetaTable("Player")

-- unsorted and gamemaster characters are off by default, same as hunger and thirst
function PLUGIN:IsTracked(character)
	local stored = character:GetData("sanityEnabled")
	if stored != nil then return stored end

	local faction = character:GetFaction()
	return faction != FACTION_UNSORTED and faction != FACTION_GAMEMASTER
end

function plymeta:IsSanityEnabled()
	local character = self:GetCharacter()

	return character != nil and ix.config.Get("sanitySystemEnabled", true) and PLUGIN:IsTracked(character)
end

-- the exact value stays here, the player only gets it rounded and only when that changes
function plymeta:SyncSanity()
	local value

	if self:IsSanityEnabled() then
		self.ixSanity = self.ixSanity or PLUGIN.MAX_SANITY
		value = math.Round(self.ixSanity)
	end

	if self:GetLocalVar("sanity") != value then
		self:SetLocalVar("sanity", value)
	end
end

function plymeta:SetSanity(amount)
	if !self:IsSanityEnabled() then return end

	self.ixSanity = math.Clamp(amount, 0, PLUGIN.MAX_SANITY)
	self:SyncSanity()
end

function plymeta:GetMentalStrength()
	local class = ix.class.GetClass(self:GetCharacter().vars.class)

	return math.max(class and class.mental_strength or 1, 0.1)
end

-- strong minds lose less and recover faster
function plymeta:AddSanity(amount)
	if amount == 0 or !self:IsSanityEnabled() then return end

	local strength = self:GetMentalStrength()

	amount = amount * ix.config.Get("sanityChangeMultiplier", 1)
	amount = amount < 0 and amount / strength or amount * strength

	self:SetSanity((self.ixSanity or PLUGIN.MAX_SANITY) + amount)
end

function PLUGIN:PlayerLoadedCharacter(client, character)
	client.ixSanity = character:GetData("sanity", self.MAX_SANITY)
	client.ixNextSanity = nil
	client:SetBreakdown(0)
	client.ixHasHabit = nil
	client.ixFetishTimes = nil
	client.ixLastRead = nil
	client.ixLastDiary = nil
	client.ixNextMemory = nil
	client.ixNextCalibration = nil
	client.ixInspection = nil
	client:SyncSanity()
end

function PLUGIN:CharacterPreSave(character)
	local client = character:GetPlayer()

	if IsValid(client) and client:GetCharacter() == character and client.ixSanity then
		character:SetData("sanity", math.Round(client.ixSanity, 1), true)
	end
end

local WITNESS_RANGE = 900

function PLUGIN:PlayerDeath(client)
	client:SetSanity(self.MAX_SANITY)
	client:SetBreakdown(0)

	local loss = ix.config.Get("sanityWitness", 8)
	if loss <= 0 then return end

	for _, witness in ipairs(player.GetAll()) do
		if witness == client or !witness:Alive() or !witness:GetCharacter() or witness:GetMoveType() == MOVETYPE_NOCLIP then continue end
		if witness:GetPos():DistToSqr(client:GetPos()) > WITNESS_RANGE * WITNESS_RANGE then continue end

		-- hearing it from the next room doesn't count
		if witness:VisibleVec(client:WorldSpaceCenter()) then
			witness:AddSanity(-loss)
		end
	end
end

-- a number property of the area they're in, the strongest one where areas overlap
function PLUGIN:GetAreaProperty(client, name)
	local position = client:GetPos() + client:OBBCenter()
	local strongest = 0

	for _, area in pairs(ix.area.stored) do
		-- areas made before this plugin don't have the property
		local value = area.properties and tonumber(area.properties[name]) or 0

		if math.abs(value) > math.abs(strongest) and position:WithinAABox(area.startPosition, area.endPosition) then
			strongest = value
		end
	end

	return strongest
end

local function hasGun(client)
	for _, weapon in ipairs(client:GetWeapons()) do
		-- fists, keys, radios and melee weapons don't use ammo
		if weapon:GetPrimaryAmmoType() != -1 then
			return true
		end
	end

	return false
end

function PLUGIN:GetPassiveSanityChange(client)
	local change = ix.config.Get("sanityBaseChange", 0.5) + self:GetAreaProperty(client, "sanity")

	if hasGun(client) then
		change = change + 0.5
	end

	if client:Health() < client:GetMaxHealth() * 0.3 then
		change = change - 1
	end

	-- passed out from sleepiness or lying down, being downed isn't restful
	if client.IsSleeping and client:IsSleeping() and !client.kahsDowned then
		change = change + ix.config.Get("sanitySleep", 3)
	end

	-- Replikas calm down in their own way
	if client.ixHasHabit then
		change = change + 0.5
	end

	-- up to -1.5 for a lost Persona and -2 for the worst bioresonant sickness
	local persona, sickness = client:GetPersonaDegradation(), client:GetBioresonantSickness()

	if persona >= 50 then
		change = change - persona / 100 * 1.5
	end

	if sickness >= 20 then
		change = change - sickness / 100 * 2
	end

	return change
end

-- how close someone is to fainting, from 0 to 1. The player only gets it in steps of 2%
function plymeta:SetBreakdown(amount)
	self.ixBreakdown = math.Clamp(amount, 0, 1)

	local value = math.floor(self.ixBreakdown * 50) / 50

	if self:GetLocalVar("breakdown", 0) != value then
		self:SetLocalVar("breakdown", value)
	end
end

local function canFaint(client)
	-- staff can make people immune with /CharHealthImmunity
	if client.KAHS_IsImmune and client:KAHS_IsImmune() then return false end

	-- it could have been disabled during the tackle
	return client:IsSanityEnabled() and !client:InVehicle()
end

function PLUGIN:Faint(client)
	local length = ix.config.Get("sanityFaintLength", 30)

	client:SetBreakdown(0)
	-- the mind gets a break, the same for everyone
	client:SetSanity((client.ixSanity or self.MAX_SANITY) + ix.config.Get("sanityFaintRecovery", 50))
	ix.chat.Send(client, "me", L("sanityFaints", client))
	client:SetRagdolled(true, length)

	net.Start("ixSanityFaint")
		net.WriteFloat(length)
	net.Send(client)
end

-- seconds from when it starts to come for them until they faint. The tackle itself is in cl_peripheral.lua
local TACKLE_LENGTH = 3.5

function PLUGIN:StartTackle(client)
	-- nothing to see, so nothing to wait for
	if !ix.config.Get("sanityHallucinations", true) or !client:CanBeJumpscared() then
		self:Faint(client)
		return
	end

	local character = client:GetCharacter()
	client.ixTackled = true

	net.Start("ixSanityTackle")
		net.WriteFloat(TACKLE_LENGTH)
	net.Send(client)

	timer.Simple(TACKLE_LENGTH, function()
		if !IsValid(client) then return end

		client.ixTackled = nil

		-- it tries again when they are still insane after this
		if !client:Alive() or client:GetCharacter() != character or !canFaint(client)
		or IsValid(client.ixRagdoll) or client.kahsDowned or client:GetMoveType() == MOVETYPE_NOCLIP then
			return
		end

		PLUGIN:Faint(client)
	end)
end

-- once a second
function PLUGIN:UpdateBreakdown(client)
	-- too late to do anything about it
	if client.ixTackled then return end

	local old = client.ixBreakdown or 0
	local step = 1 / (ix.config.Get("sanityFaintTime", 5) * 60)

	-- lying down helps, and staff in observer don't faint
	local bInsane = ix.config.Get("sanityFaint", true) and client:IsSanityEnabled()
		and (client.ixSanity or self.MAX_SANITY) <= self.levels[1]
		and !IsValid(client.ixRagdoll) and !client.kahsDowned
		and (client:GetMoveType() != MOVETYPE_NOCLIP or client:InVehicle())

	if !bInsane then
		if old > 0 then
			-- gone at once when their sanity isn't tracked anymore
			client:SetBreakdown(client:IsSanityEnabled() and old - step * 3 or 0)
		end

		return
	end

	client:SetBreakdown(old + step)

	-- so they have a chance to do something about it
	if old < 0.5 and client.ixBreakdown >= 0.5 then
		client:NotifyLocalized("sanityFaintSoon")
	elseif old < 0.8 and client.ixBreakdown >= 0.8 then
		client:NotifyLocalized("sanityFaintVerySoon")
	end

	if client.ixBreakdown >= 1 and canFaint(client) then
		self:StartTackle(client)
	end
end

timer.Create("ixSanity", 1, 0, function()
	for _, client in ipairs(player.GetAll()) do
		if client:Alive() and client:GetCharacter() then
			PLUGIN:UpdateBreakdown(client)
		end

		if !client:Alive() or !client:IsSanityEnabled() then continue end

		local interval = ix.config.Get("sanityInterval", 30)
		client.ixNextSanity = client.ixNextSanity or CurTime() + interval

		if client.ixNextSanity <= CurTime() then
			client.ixNextSanity = CurTime() + interval

			-- staff flying around in observer
			if client:GetMoveType() != MOVETYPE_NOCLIP or client:InVehicle() then
				client:AddSanity(PLUGIN:GetPassiveSanityChange(client))
			end
		end
	end
end)

function PLUGIN:GetFists(client)
	local sanity = client:GetSanity()
	if !sanity or !ix.config.Get("sanityFists", true) then return end

	for _, fists in ipairs(self.fists) do
		if sanity < fists.below then
			return fists
		end
	end
end

-- changes the context instead of returning, returning would skip the strength plugin
function PLUGIN:GetPlayerPunchDamage(client, damage, context)
	local fists = self:GetFists(client)

	if fists then
		context.damage = context.damage * fists.damage
	end
end

function PLUGIN:PostEntityTakeDamage(victim, dmginfo, took)
	if !took or !victim:IsPlayer() then return end

	local attacker, inflictor = dmginfo:GetAttacker(), dmginfo:GetInflictor()
	local attacked = IsValid(attacker) and attacker:IsPlayer() and attacker != victim

	-- before the changes below, so the same hit doesn't push them into the next tier
	local fists = attacked and IsValid(inflictor) and inflictor:GetClass() == "ix_hands" and self:GetFists(attacker)

	-- health statuses tick all the time, only what caused them counts
	if ix.config.Get("sanityDamage", true) and !victim.kahsStatusDamage then
		local loss = math.Clamp(dmginfo:GetDamage(), 0, 90) * ix.config.Get("sanityDamageLoss", 0.1)

		-- dying already resets it
		if victim:Alive() then
			victim:AddSanity(-loss)
		end

		if attacked then
			attacker:AddSanity(-loss * 0.75)
		end
	end

	if fists then
		attacker:AddSanity(-fists.cost)

		if attacker:Alive() and attacker:Health() < attacker:GetMaxHealth() then
			attacker:SetHealth(math.min(attacker:Health() + fists.heal, attacker:GetMaxHealth()))
		end
	end
end
