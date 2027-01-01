local PLUGIN = PLUGIN

util.AddNetworkString("ixGestaltMemory")
util.AddNetworkString("ixPersonaInfo")

local STEP = 10 -- seconds between updates
local MINUTES = STEP / 60

local NEAR = 400
local ALONE = 500
local EVENT_TIME = 600 -- how long reading, writing or a shower keeps helping

local plymeta = FindMetaTable("Player")

-- staff in observer, sitting in a vehicle counts as noclip too
local function isAround(client)
	return client:Alive() and client:GetCharacter() != nil and (client:GetMoveType() != MOVETYPE_NOCLIP or client:InVehicle())
end

local function isNear(client, position, range)
	return client:GetPos():DistToSqr(position) <= range * range
end

-- everything that several people could be near, collected once per update
local function getSurroundings()
	local around = {people = {}, music = {}, plants = {}, mirrors = {}}

	for _, client in ipairs(player.GetAll()) do
		if isAround(client) then
			table.insert(around.people, client)
		end

		-- a music player they carry
		if client:GetNetVar("musicPlayerPlaying") then
			table.insert(around.music, client)
		end
	end

	for _, entity in ipairs(ents.FindByClass("ix_item")) do
		local item = entity:GetItemTable()

		if item and entity:GetNetVar("musicPlayerPlaying") then
			table.insert(around.music, entity)
		elseif item and item.uniqueID == "lilium_plant" then
			table.insert(around.plants, entity)
		end
	end

	-- the hydroponics department's trays, only the ones with something in them
	for _, entity in ipairs(ents.FindByClass("ix_hydroponic_tray")) do
		if entity:GetCrop() != "" then
			table.insert(around.plants, entity)
		end
	end

	around.mirrors = ents.FindByClass("func_reflective_glass")

	return around
end

local function anyNear(client, entities, range)
	for _, entity in ipairs(entities) do
		if entity != client and isNear(client, entity:WorldSpaceCenter(), range) then
			return true
		end
	end

	return false
end

-- each returns whether the client is doing it right now, the names are the phrases personaHabit_<key>
PLUGIN.habits = {
	music = function(client, around)
		return client:GetNetVar("musicPlayerPlaying") != nil or anyNear(client, around.music, NEAR)
	end,
	plants = function(client, around)
		return anyNear(client, around.plants, 200)
	end,
	mirror = function(client, around)
		return anyNear(client, around.mirrors, 150)
	end,
	company = function(client, around)
		return anyNear(client, around.people, 250)
	end,
	alone = function(client, around)
		return !anyNear(client, around.people, ALONE)
	end,
	commander = function(client, around)
		for _, other in ipairs(around.people) do
			local _, name = PLUGIN:GetReplikaInfo(other:GetCharacter())

			if other != client and name == "FKLR" and isNear(client, other:GetPos(), NEAR) then
				return true
			end
		end

		return false
	end,
	-- the maintenance department's showers set ixLastShower, standing in water is a bath
	shower = function(client)
		return client:WaterLevel() > 0 or (client.ixLastShower or -EVENT_TIME) > CurTime() - EVENT_TIME
	end,
	books = function(client)
		return (client.ixLastRead or -EVENT_TIME) > CurTime() - EVENT_TIME
	end,
	diary = function(client)
		return (client.ixLastDiary or -EVENT_TIME) > CurTime() - EVENT_TIME
	end,
	sleep = function(client)
		return client.IsSleeping != nil and client:IsSleeping() and !client.kahsDowned
	end
}

-- reading and writing, the hook runs once the item allowed the action
function PLUGIN:PlayerInteractItem(client, action, item)
	if item.base == "base_writing" then
		if action == "Edit" and (item.uniqueID == "diary" or item.uniqueID == "notepad") then
			-- the item only asks for a pen after this
			if ix.plugin.Get("writing"):HasWritingTool(client) then
				client.ixLastDiary = CurTime()
			end
		elseif action == "View" then
			client.ixLastRead = CurTime()
		end
	elseif item.category == "Photos" and action == "take" then
		self:TryMemory(client, "photos", 0.5)
	end
end

function PLUGIN:GetActiveHabit(client, around)
	local info = self:GetReplikaInfo(client:GetCharacter())

	for _, name in ipairs(info.habits) do
		if self.habits[name](client, around) then
			return name
		end
	end

	return self.habits.diary(client) and "diary" or self.habits.sleep(client) and "sleep" or nil
end

-- ADLRs get bored of each kind of object after a while, and like it again after twice that time
function PLUGIN:IsBoredOf(client, uniqueID)
	client.ixFetishTimes = client.ixFetishTimes or {}

	local limit = ix.config.Get("personaBoredTime", 30) * 60
	local seen = client.ixFetishTimes[uniqueID]

	if !seen or seen < CurTime() - limit * 3 then
		seen = CurTime()
		client.ixFetishTimes[uniqueID] = seen
	end

	return seen < CurTime() - limit
end

function PLUGIN:GetFetishObject(client)
	local character = client:GetCharacter()
	local info = self:GetReplikaInfo(character)
	if !info.fetish then return end

	local tested = {}

	for _, item in pairs(character:GetInventory():GetItems()) do
		if !tested[item.uniqueID] and (table.HasValue(info.fetish, item.uniqueID) or table.HasValue(info.fetish, item.base)) then
			tested[item.uniqueID] = true

			if !info.bored or !self:IsBoredOf(client, item.uniqueID) then
				return item
			end
		end
	end
end

function PLUGIN:CanDegrade(client)
	return ix.config.Get("AdvancedHealingSystemEnabled", true) and ix.config.Get("personaSystemEnabled", true)
		and client.KAHS_GetStatusLevel != nil and client:IsSanityEnabled() and client:IsReplika()
end

function plymeta:GetPersonaDegradation()
	return self.KAHS_GetStatusLevel and self:KAHS_GetStatusLevel(PLUGIN.PERSONA) or 0
end

function plymeta:GetBioresonantSickness()
	return self.KAHS_GetStatusLevel and self:KAHS_GetStatusLevel(PLUGIN.SICKNESS) or 0
end

local function getStage(level)
	return math.min(math.floor(level / 25), 3)
end

local function getHabitNames(info)
	local names = table.Copy(info.habits)
	table.insert(names, "diary")

	return names
end

function PLUGIN:SendPersonaInfo(client, stage)
	if !self:CanDegrade(client) then
		client:NotifyLocalized("personaNotTracked")
		return
	end

	local info = self:GetReplikaInfo(client:GetCharacter())

	net.Start("ixPersonaInfo")
		net.WriteUInt(stage or 0, 3)
		net.WriteString(self:GetActiveHabit(client, getSurroundings()) or "")
		net.WriteBool(self:GetFetishObject(client) != nil)
		net.WriteBool(info.fetish != nil)
		net.WriteTable(getHabitNames(info))
	net.Send(client)
end

-- moves it by an amount in percent, strong minds hold together better. Returns the new level
function PLUGIN:AddPersonaDegradation(client, amount, bCalibration)
	if amount == 0 or !self:CanDegrade(client) then return end

	local old = client:GetPersonaDegradation()

	if amount > 0 then
		amount = amount / client:GetMentalStrength()
	elseif !bCalibration and old >= self.criticalPersona then
		return
	end

	client:KAHS_SetStatusLevel(self.PERSONA, old + amount)

	local stage = getStage(client:GetPersonaDegradation())

	if stage > getStage(old) then
		self:SendPersonaInfo(client, stage)

		if stage == 3 then
			ix.log.Add(client, "persona")
		end
	end
end

ix.log.AddType("persona", function(client)
	return string.format("%s has critical persona degradation.", client:Name())
end, FLAG_WARNING)

function PLUGIN:GetPersonaRate(client, habit, fetish, bCadreLost)
	local rate = ix.config.Get("personaDecay", 0.4)
	local level = client:GetSanityLevel()

	if level == 1 then
		rate = rate + 1
	elseif level == 2 then
		rate = rate + 0.5
	end

	rate = rate + client:GetBioresonantSickness() / 100

	if bCadreLost then
		rate = rate + 2
	end

	if habit then
		rate = rate - ix.config.Get("personaHabitRelief", 1)
	end

	if fetish then
		rate = rate - ix.config.Get("personaFetishRelief", 0.3)
	end

	return rate
end

-- Bioresonance --

-- percent of sickness per minute from everything around
function PLUGIN:GetResonance(client, around)
	local resonance = self:GetAreaProperty(client, "resonance")

	for _, other in ipairs(around.people) do
		if other != client and other:IsBioresonant() and isNear(client, other:GetPos(), ALONE) then
			-- an unstable bioresonant can't hold it in
			local persona = other:GetPersonaDegradation()

			if persona >= 50 then
				resonance = resonance + persona / 100 * 3
			end

			if other:GetSanityLevel() == 1 then
				resonance = resonance + 1.5
			end
		end
	end

	-- they're used to it
	return math.max(client:IsBioresonant() and resonance * 0.5 or resonance, 0)
end

local function canGetSick(client)
	return ix.config.Get("AdvancedHealingSystemEnabled", true) and ix.config.Get("resonanceEnabled", true)
		and client.KAHS_GetStatusLevel != nil and client:IsSanityEnabled()
end

local telepathy = {t = true, tbr = true, tpm = true, tpmit = true}

-- returns nothing, returning would replace the message
function PLUGIN:PlayerMessageSend(speaker, chatType)
	if !telepathy[chatType] or !IsValid(speaker) then return end

	local amount = ix.config.Get("resonanceTelepathy", 0.5)
	if amount <= 0 then return end

	for _, client in ipairs(player.GetAll()) do
		if client != speaker and client:Alive() and canGetSick(client) and !client:IsBioresonant()
		and isNear(client, speaker:GetPos(), NEAR) then
			client:KAHS_SetStatusLevel(self.SICKNESS, client:GetBioresonantSickness() + amount)
		end
	end
end

local function showSymptom(client, phrase)
	if !ix.config.Get("personaVisibleSymptoms", true) or (client.ixNextSymptom or 0) > CurTime() then return false end

	client.ixNextSymptom = CurTime() + math.random(240, 480)
	ix.chat.Send(client, "me", ix.lang.stored.english[phrase .. math.random(1, 3)])

	return true
end

function PLUGIN:UpdateSickness(client, around)
	if !canGetSick(client) then
		if client:GetLocalVar("resonance") then
			client:SetLocalVar("resonance", nil)
		end

		return
	end

	local resonance = self:GetResonance(client, around)
	local rounded = resonance > 0 and math.max(math.Round(resonance, 1), 0.1) or nil

	-- the static on their screen warns them before the sickness does
	if client:GetLocalVar("resonance") != rounded then
		client:SetLocalVar("resonance", rounded)
	end

	local old = client:GetBioresonantSickness()
	local change = resonance > 0 and resonance or -ix.config.Get("resonanceRecovery", 1.5)

	if old > 0 or change > 0 then
		client:KAHS_SetStatusLevel(self.SICKNESS, old + change * MINUTES)
	end

	local level = client:GetBioresonantSickness()

	if level >= 40 and math.random(1, 100) <= level / 5 and showSymptom(client, "sicknessSymptom") then
		local trace = util.TraceLine({
			start = client:GetPos() + Vector(0, 0, 10),
			endpos = client:GetPos() - Vector(0, 0, 50),
			filter = client
		})

		util.Decal("Blood", trace.HitPos + trace.HitNormal, trace.HitPos - trace.HitNormal)
	end
end

-- KLBR feedback loop --

local function pullSanity(client, target, most)
	if !client.ixSanity then return end

	client:SetSanity(math.Approach(client.ixSanity, target, most))
end

-- KLBRs take on the average sanity around them, then everyone near them drifts toward theirs
function PLUGIN:UpdateFeedback(around)
	local kolibris, lost = {}, 0
	if !ix.config.Get("personaFeedbackLoop", true) then return kolibris, false end

	for _, client in ipairs(around.people) do
		local _, name = self:GetReplikaInfo(client:GetCharacter())

		if name == "KLBR" and client:IsSanityEnabled() then
			table.insert(kolibris, client)

			if client:GetPersonaDegradation() >= 50 then
				lost = lost + 1
			end
		end
	end

	for _, kolibri in ipairs(kolibris) do
		local near, total = {}, 0

		for _, other in ipairs(around.people) do
			if other != kolibri and other.ixSanity and other:IsSanityEnabled() and isNear(kolibri, other:GetPos(), NEAR) then
				table.insert(near, other)
				total = total + other.ixSanity
			end
		end

		if #near > 0 and kolibri.ixSanity then
			pullSanity(kolibri, total / #near, 1)

			for _, other in ipairs(near) do
				pullSanity(other, kolibri.ixSanity, other:IsBioresonant() and 0.5 or 0.25)
			end
		end
	end

	-- a cadre holds its units together until most of it is gone, one alone isn't a cadre
	return kolibris, #kolibris > 1 and lost > #kolibris / 2
end

-- Gestalt memories --

-- how easily photos or music do it to this Replika, 0 is never
function PLUGIN:GetMemorySensitivity(client, cause)
	return self:GetReplikaInfo(client:GetCharacter())[cause] or 1
end

function PLUGIN:TryMemory(client, cause, chance)
	if !client:Alive() or !self:CanDegrade(client) or !ix.config.Get("gestaltMemories", true) then return false end
	if (client.ixNextMemory or 0) > CurTime() then return false end

	local sensitivity = self:GetMemorySensitivity(client, cause)
	if math.random() >= chance * sensitivity then return false end

	client.ixNextMemory = CurTime() + ix.config.Get("gestaltMemoryCooldown", 180)
	self:ShowMemory(client)

	client:AddSanity(-2)
	self:AddPersonaDegradation(client, math.max(sensitivity, 1))

	return true
end

-- the more degraded, the longer and more broken it is
function PLUGIN:ShowMemory(client)
	net.Start("ixGestaltMemory")
		net.WriteFloat(client:GetPersonaDegradation() / 100)
	net.Send(client)
end

function PLUGIN:UpdateMemories(client, around)
	local level = client:GetPersonaDegradation()

	if self:GetAreaProperty(client, "memories") > 0 then
		self:TryMemory(client, "place", 0.1 * self:GetAreaProperty(client, "memories"))
	end

	if anyNear(client, around.music, NEAR) then
		self:TryMemory(client, "music", 0.03)
	end

	-- a photo right in front of them
	local entity = client:GetEyeTrace().Entity

	if IsValid(entity) and entity:GetClass() == "ix_item" and isNear(client, entity:GetPos(), 120) then
		local item = entity:GetItemTable()

		if item and item.category == "Photos" then
			self:TryMemory(client, "photos", 0.3)
		end
	end

	-- and on their own once it's coming apart
	if level >= 25 then
		self:TryMemory(client, "degradation", level / 100 * 0.08)
	end
end

-- Everything together --

function PLUGIN:UpdatePersona(client, around, bCadreLost)
	local habit = self:GetActiveHabit(client, around)
	local fetish = self:GetFetishObject(client)

	-- used by the passive sanity change
	client.ixHasHabit = habit != nil

	self:AddPersonaDegradation(client, self:GetPersonaRate(client, habit, fetish, bCadreLost) * MINUTES)
	self:UpdateMemories(client, around)

	if client:GetPersonaDegradation() >= 50 and math.random(1, 10) == 1 then
		showSymptom(client, "personaSymptom")
	end
end

function PLUGIN:UpdateMinds()
	local around = getSurroundings()
	local kolibris, bCadreLost = self:UpdateFeedback(around)

	for _, client in ipairs(player.GetAll()) do
		if !isAround(client) then continue end

		self:UpdateSickness(client, around)

		if self:CanDegrade(client) then
			self:UpdatePersona(client, around, bCadreLost and table.HasValue(kolibris, client))
		else
			client.ixHasHabit = nil
		end
	end
end

timer.Create("ixPersona", STEP, 0, function()
	PLUGIN:UpdateMinds()
end)
