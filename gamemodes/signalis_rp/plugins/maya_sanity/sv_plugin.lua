local PLUGIN = PLUGIN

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

function PLUGIN:PlayerDeath(client)
	client:SetSanity(self.MAX_SANITY)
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

timer.Create("ixSanity", 1, 0, function()
	for _, client in ipairs(player.GetAll()) do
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
		local damage = math.Clamp(dmginfo:GetDamage(), 1, 90)

		-- dying already resets it
		if victim:Alive() then
			victim:AddSanity(-damage * 0.4)
		end

		if attacked then
			attacker:AddSanity(-damage * 0.3)
		end
	end

	if fists then
		attacker:AddSanity(-fists.cost)

		if attacker:Alive() and attacker:Health() < attacker:GetMaxHealth() then
			attacker:SetHealth(math.min(attacker:Health() + fists.heal, attacker:GetMaxHealth()))
		end
	end
end
