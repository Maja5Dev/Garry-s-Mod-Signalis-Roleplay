local PLUGIN = PLUGIN

local STEP = 10 -- seconds between updates
local MINUTES = STEP / 60
local CONTACT_RANGE = 250

local plymeta = FindMetaTable("Player")

local function isAround(client)
	return client:Alive() and client:GetCharacter() != nil and (client:GetMoveType() != MOVETYPE_NOCLIP or client:InVehicle())
end

-- The exact level is kept here and not in the health status, which is gone after dying
function plymeta:GetCorruption()
	return self.ixCorruption or 0
end

function PLUGIN:CanCorrupt(client)
	return ix.config.Get("corruptionEnabled", true) and ix.config.Get("AdvancedHealingSystemEnabled", true)
		and client.KAHS_SetStatusLevel != nil and client:GetCharacter() != nil and client:IsReplika()
		and !client:KAHS_IsImmune()
		-- unsorted and gamemaster characters, the same ones that don't have sanity
		and (!client.IsSanityEnabled or client:IsSanityEnabled())
end

-- How much of it gets through to them. The Choir listens with modified dampeners, the ALF cuts the bioresonance out.
function PLUGIN:GetExposure(client, bRadio)
	if (client:IsCorruptionDampened()) then return 0 end

	local faction = client:Team()

	if (faction == FACTION_CHOIR) then
		return bRadio and 0 or 0.25
	elseif (faction == FACTION_ALF) then
		return 0.5
	end

	return 1
end

function plymeta:IsCorruptionDampened()
	return (self.ixDampenedUntil or 0) > CurTime()
end

-- Models --

-- every Maya model has the same bodygroups, so they keep their hair and clothes
local function changeModel(client, model)
	local groups, skin = {}, client:GetSkin()

	for i = 0, client:GetNumBodyGroups() - 1 do
		groups[i] = client:GetBodygroup(i)
	end

	client:SetModel(model)
	client:SetSkin(skin)

	for k, v in pairs(groups) do
		client:SetBodygroup(k, v)
	end

	client:SetupHands()
end

function PLUGIN:GetNormalModel(model)
	return table.KeyFromValue(self.models, model:lower())
end

-- Only the player gets the other model and never the character, so they are themselves again without it
function PLUGIN:UpdateModel(client, bLost)
	local character = client:GetCharacter()
	-- an outfit put on while lost remembers that model and gives it to the character when it's taken off
	local normal = self:GetNormalModel(character:GetModel())

	if (normal) then
		character.vars.model = normal
		character:SetModel(normal)
	end

	local model = Schema:GetNormalModel(client:GetModel():lower())

	if (bLost) then
		local lost = self.models[model]

		if (lost and ix.config.Get("corruptionModels", true) and file.Exists(lost, "GAME")) then
			changeModel(client, lost)
		end
	else
		normal = self:GetNormalModel(model)

		if (normal) then
			changeModel(client, normal)
		end
	end
end

-- Level --

-- the corrupted decide who they attack once, so they have to look again
local function updateNPCs(client)
	for _, nextbot in ipairs(SIGCOR and SIGCOR.List or {}) do
		if (IsValid(nextbot) and nextbot.UpdateRelationshipWith) then
			nextbot:UpdateRelationshipWith(client)
		end
	end
end

-- everything that follows from the level, also run regularly because spawning and healing undo parts of it
function PLUGIN:SyncCorruption(client)
	if (!client:GetCharacter()) then return end

	local level = self:CanCorrupt(client) and client:GetCorruption() or 0
	local stage = self:GetStage(level)
	local visible = stage >= self.VISIBLE and stage or nil
	local bWasLost = client:IsLost()

	if (client:GetNetVar("corruption") != visible) then
		client:SetNetVar("corruption", visible)
	end

	if (bWasLost != client:IsLost()) then
		updateNPCs(client)
	end

	if (!client:Alive()) then return end

	if (client.KAHS_GetStatusLevel and client:KAHS_GetStatusLevel(self.STATUS) != level) then
		client:KAHS_SetStatusLevel(self.STATUS, level)
	end

	self:UpdateModel(client, stage == self.LOST)
end

function plymeta:SetCorruption(level)
	local old = PLUGIN:GetStage(self:GetCorruption())

	self.ixCorruption = math.Clamp(level, 0, 100)
	PLUGIN:SyncCorruption(self)

	local stage = PLUGIN:GetStage(self.ixCorruption)
	if (stage == old) then return end

	if (stage > old) then
		self:ChatNotifyLocalized("corruptionStage" .. stage)

		if (stage >= PLUGIN.CONTAGIOUS) then
			ix.log.Add(self, "corruption", stage)
		end

		if (stage == PLUGIN.LOST and self:Alive()) then
			ix.chat.Send(self, "me", ix.lang.stored.english.corruptionLost)
			self:EmitSound("eternalis/environment/npc/creature_suffering.wav", 75, 85)
		end
	else
		self:ChatNotifyLocalized(stage == 0 and "corruptionGone" or "corruptionBetter")
	end
end

-- Strong minds hold out longer. bRadio: whether it came through a radio
function plymeta:AddCorruption(amount, bRadio)
	if (amount == 0 or !PLUGIN:CanCorrupt(self)) then return end

	if (amount > 0) then
		amount = amount * ix.config.Get("corruptionMultiplier", 1) * PLUGIN:GetExposure(self, bRadio)
		amount = amount / (self.GetMentalStrength and self:GetMentalStrength() or 1)

		if (amount <= 0) then return end
	end

	self:SetCorruption(self:GetCorruption() + amount)
end

ix.log.AddType("corruption", function(client, stage)
	return string.format(stage == PLUGIN.LOST and "%s is lost to corruption." or "%s is badly corrupted.", client:Name())
end, FLAG_WARNING)

ix.log.AddType("corruptionSet", function(client, name, level)
	return string.format("%s set the corruption of %s to %s%%.", client:Name(), name, level)
end, FLAG_NORMAL)

-- What causes it --

-- percent per minute from everything around them
function PLUGIN:GetSources(client, contagious)
	local rate = 0
	local sanity = ix.plugin.Get("maya_sanity")

	if (sanity and sanity.GetAreaProperty) then
		rate = math.max(sanity:GetAreaProperty(client, "corruption"), 0)
	end

	-- bioresonance they can't shake off, and nobody left in there to resist
	if (client.GetBioresonantSickness and client:GetBioresonantSickness() >= 50) then
		rate = rate + client:GetBioresonantSickness() / 100
	end

	if (client.GetPersonaDegradation and client:GetPersonaDegradation() >= 75) then
		rate = rate + 0.75
	end

	local contact = 0
	local position = client:GetPos()

	for _, other in ipairs(contagious) do
		if (other != client and other:GetPos():DistToSqr(position) <= CONTACT_RANGE * CONTACT_RANGE) then
			contact = contact + (other:IsPlayer() and 1 or 0.5)
		end
	end

	return rate + math.min(contact, 2) * ix.config.Get("corruptionContact", 1)
end

local function getContagious()
	local contagious = {}

	for _, client in ipairs(player.GetAll()) do
		if (isAround(client) and client:GetVisibleCorruption() >= PLUGIN.CONTAGIOUS) then
			table.insert(contagious, client)
		end
	end

	for _, nextbot in ipairs(SIGCOR and SIGCOR.List or {}) do
		if (IsValid(nextbot)) then
			table.insert(contagious, nextbot)
		end
	end

	return contagious
end

-- the number stations of the sanity plugin, it decides on the client whether they're turned on
local function sendTransmission(client, strength)
	if (util.NetworkStringToID("ixSanityTransmission") == 0) then return end

	net.Start("ixSanityTransmission")
		net.WriteFloat(math.Clamp(strength, 0, 1))
	net.Send(client)
end

function PLUGIN:UpdateCorruption(client, contagious)
	if (!self:CanCorrupt(client)) then return end

	local rate = self:GetSources(client, contagious)
	local level = client:GetCorruption()

	if (level < self.stages[self.LOST]) then
		if (level >= self.stages[self.VISIBLE]) then
			rate = rate + ix.config.Get("corruptionCreep", 0.3)
		elseif (rate <= 0 and level > 0) then
			rate = -ix.config.Get("corruptionRecovery", 0.5)
		end

		client:AddCorruption(rate * MINUTES)
	end

	level = client:GetCorruption()

	if (level < self.stages[1]) then return end

	if (math.random() < level / 100 * 0.04) then
		sendTransmission(client, level / 100)
	end

	if (level >= self.stages[self.VISIBLE] and (client.ixNextCorruptionSymptom or 0) < CurTime() and math.random(1, 12) == 1) then
		client.ixNextCorruptionSymptom = CurTime() + math.random(240, 480)
		ix.chat.Send(client, "me", ix.lang.stored.english["corruptionSymptom" .. math.random(1, 4)])
	end
end

timer.Create("ixCorruption", STEP, 0, function()
	local contagious = getContagious()

	for _, client in ipairs(player.GetAll()) do
		if (isAround(client)) then
			PLUGIN:UpdateCorruption(client, contagious)
			PLUGIN:SyncCorruption(client)
		end
	end
end)

-- health statuses tick all the time, only what caused them counts
function PLUGIN:PostEntityTakeDamage(victim, dmginfo, bTook)
	if (!bTook or !victim:IsPlayer() or victim.kahsStatusDamage or !victim:Alive()) then return end

	local attacker, inflictor = dmginfo:GetAttacker(), dmginfo:GetInflictor()
	if (!IsValid(attacker) or attacker == victim) then return end

	if (attacker.IsSignalisCorrupted or (attacker:IsPlayer() and attacker:IsLost()
	and IsValid(inflictor) and inflictor:GetClass() == "ix_hands")) then
		-- a Kolibri's mind hurts several times per second, those aren't hits
		victim:AddCorruption(ix.config.Get("corruptionHit", 4) * (victim.SigCorPsychic and 0.1 or 1))
	end
end

-- changes the context instead of returning, returning would skip the strength plugin
function PLUGIN:GetPlayerPunchDamage(client, damage, context)
	if (client:IsLost()) then
		context.damage = context.damage * ix.config.Get("corruptionPunch", 1.75)
	end
end

local RADIO_TYPES = {radio = true, radio_yell = true, radio_whisper = true}

local function isLongRange(client)
	for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
		if (item.longrange and item:GetData("enabled", false) and item:GetData("active")) then
			return true
		end
	end

	return false
end

local function exposeToRadio(client, amount)
	if (client:IsReplika()) then
		client:AddCorruption(amount, true)
	elseif (client:Team() != FACTION_CHOIR and client.IsSanityEnabled and client:IsSanityEnabled()
	and client.KAHS_SetStatusLevel and ix.config.Get("AdvancedHealingSystemEnabled", true) and ix.config.Get("resonanceEnabled", true)) then
		client:KAHS_SetStatusLevel("bioresonant_sickness", client:GetBioresonantSickness() + amount)
	end
end

-- Without receivers the message is only being parsed. Returns nothing, returning would replace the message.
function PLUGIN:PlayerMessageSend(speaker, chatType, text, bAnonymous, receivers)
	if (!receivers or !RADIO_TYPES[chatType] or !IsValid(speaker) or !speaker:GetCharacter()) then return end
	if (!ix.config.Get("corruptionEnabled", true)) then return end

	local amount = ix.config.Get("corruptionRadio", 1.5)
	if (amount <= 0 or !isLongRange(speaker)) then return end

	exposeToRadio(speaker, amount)

	for _, client in ipairs(receivers) do
		if (client != speaker and isAround(client)) then
			exposeToRadio(client, amount / 2)
		end
	end
end

-- Treatment --

-- called by the calibration pod of the sanity plugin
function PLUGIN:ReplikaCalibrated(operator, patient)
	if (!self:CanCorrupt(patient) or patient:GetCorruption() <= 0) then return end

	if (self:GetStage(patient:GetCorruption()) == self.LOST and !patient:IsCorruptionDampened()) then
		operator:NotifyLocalized("corruptionNeedsDampener")
		return
	end

	patient:AddCorruption(-ix.config.Get("corruptionCalibration", 20))
end

function PLUGIN:UseDampener(target)
	target.ixDampenedUntil = CurTime() + ix.config.Get("corruptionDampenerTime", 10) * 60
	target:EmitSound("items/medshot4.wav", 60)
	target:NotifyLocalized("corruptionDampened")

	-- the lost only come back in a pod
	if (self:GetStage(target:GetCorruption()) < self.LOST) then
		target:AddCorruption(-ix.config.Get("corruptionDampener", 15))
	end
end

-- Characters --

function PLUGIN:PlayerLoadedCharacter(client, character)
	client.ixCorruption = character:GetData("corruption", 0)
	client.ixDampenedUntil = nil
	client.ixNextCorruptionSymptom = nil

	-- after the health statuses are loaded and the model is set
	timer.Simple(0.5, function()
		if (IsValid(client) and client:GetCharacter() == character) then
			self:SyncCorruption(client)
		end
	end)
end

function PLUGIN:CharacterPreSave(character)
	local client = character:GetPlayer()

	if (IsValid(client) and client:GetCharacter() == character and client.ixCorruption) then
		character:SetData("corruption", client.ixCorruption > 0 and math.Round(client.ixCorruption, 2) or nil, true)
	end
end

function PLUGIN:PlayerDeath(client)
	client.ixCorruption = math.max(client:GetCorruption() - ix.config.Get("corruptionDeath", 50), 0)
	client.ixDampenedUntil = nil
end

function PLUGIN:PlayerSpawn(client)
	timer.Simple(0.5, function()
		if (IsValid(client) and client:GetCharacter()) then
			self:SyncCorruption(client)
		end
	end)
end

-- NPCs, from the drgbase_signalis_corrupted addon --

function PLUGIN:InitPostEntity()
	if (!SIGCOR or !SIGCOR.IsFriend or SIGCOR.ixIsFriend) then return end

	SIGCOR.ixIsFriend = SIGCOR.IsFriend

	function SIGCOR.IsFriend(entity)
		if (entity:IsPlayer() and entity:IsLost() and ix.config.Get("corruptionFriendlyNPCs", true)) then
			return true
		end

		return SIGCOR.ixIsFriend(entity)
	end
end
