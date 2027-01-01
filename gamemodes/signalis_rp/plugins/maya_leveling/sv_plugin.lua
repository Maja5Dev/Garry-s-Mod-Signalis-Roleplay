local PLUGIN = PLUGIN

local PAGE_SIZE = 50
local CACHE_TIME = 15 -- seconds until the leaderboard is read from the database again
local KILL_CREDIT_TIME = 120 -- seconds a hit counts for, if they bleed out or give up because of it

util.AddNetworkString("ixLeaderboard")

-- The character has to be in use, experience is sent to its player.
function PLUGIN:GiveExperience(character, amount)
	amount = math.Round(amount)

	if (!ix.config.Get("levelsEnabled", true) or amount <= 0) then return end

	local oldLevel = self:GetLevel(character)
	character:SetExperience(character:GetExperience() + amount)

	local level = self:GetLevel(character)

	if (level > oldLevel) then
		local client = character:GetPlayer()

		client:NotifyLocalized("levelUp", level)
		hook.Run("CharacterLevelUp", client, character, level, oldLevel)
	end
end

timer.Create("ixLevelSurvival", 60, 0, function()
	for _, client in player.Iterator() do
		local character = client:GetCharacter()
		if (!character or !client:Alive()) then continue end

		-- nobody keeps their view perfectly still for a minute
		local angles = client:EyeAngles()
		local bMoved = client.ixLevelAngles != angles
		client.ixLevelAngles = angles

		if (bMoved) then
			PLUGIN:GiveExperience(character, ix.config.Get("levelSurvivalExperience", 2))
		end
	end
end)

-- Downed people die from giving up or from their wounds, so whoever hurt them has to be remembered.
function PLUGIN:PostEntityTakeDamage(entity, dmginfo)
	if (!entity:IsPlayer() or entity.kahsStatusDamage) then return end

	-- hitting someone who was already down isn't what killed them
	if (entity.kahsDowned and entity.kahsDownedGrace < CurTime()) then return end

	local attacker = dmginfo:GetAttacker()
	if (!IsValid(attacker) or attacker == entity) then return end

	if (attacker:IsPlayer()) then
		entity.ixLastHit = {client = attacker, character = attacker:GetCharacter(), time = CurTime()}
	elseif (attacker:IsNPC() or attacker:IsNextBot()) then
		entity.ixLastHit = nil
	end
end

-- The player and character that killed someone, if there is one
function PLUGIN:GetKiller(victim, attacker)
	if (IsValid(attacker) and attacker != victim) then
		if (attacker:IsPlayer()) then
			return attacker, attacker:GetCharacter()
		elseif (attacker:IsNPC() or attacker:IsNextBot()) then
			return
		end
	end

	local hit = victim.ixLastHit
	if (!hit) then return end

	-- they can lie there for minutes, so it counts from when they went down
	local time = victim.kahsDowned and victim.kahsDownedGrace or CurTime()

	-- they could have left or switched characters
	if (time - hit.time <= KILL_CREDIT_TIME and IsValid(hit.client) and hit.client:GetCharacter() == hit.character) then
		return hit.client, hit.character
	end
end

-- Not PlayerDeath, they don't count as downed anymore by then.
function PLUGIN:DoPlayerDeath(client, attacker)
	local victim = client:GetCharacter()
	local killer, character = self:GetKiller(client, attacker)

	client.ixLastHit = nil

	if (!victim or !character) then return end

	character:SetPlayerKills(character:GetPlayerKills() + 1)

	killer.ixKillTimes = killer.ixKillTimes or {}

	local id = victim:GetID()
	local lastKill = killer.ixKillTimes[id]

	if (!lastKill or CurTime() - lastKill >= ix.config.Get("levelRepeatTime", 10) * 60) then
		killer.ixKillTimes[id] = CurTime()
		self:GiveExperience(character, ix.config.Get("levelPlayerExperience", 50))
	end
end

function PLUGIN:PlayerSpawn(client)
	client.ixLastHit = nil
end

function PLUGIN:OnNPCKilled(npc, attacker)
	-- corrupted can get up and die again
	if (npc.ixKillCounted or !IsValid(attacker) or !attacker:IsPlayer()) then return end

	local character = attacker:GetCharacter()
	if (!character) then return end

	npc.ixKillCounted = true
	character:SetNpcKills(character:GetNpcKills() + 1)

	local scale = math.Clamp(npc:GetMaxHealth() / 100, 0.5, 5)
	self:GiveExperience(character, ix.config.Get("levelNpcExperience", 10) * scale)
end

-- A permanent ban is how characters die for good, by choice, permakill or staff. Temporary ones have a number here.
function PLUGIN:UpdateDeathTime(character)
	local bDead = character:GetData("banned") == true

	if (bDead and character:GetDeathTime() == 0) then
		character:SetDeathTime(os.time())
	elseif (!bDead and character:GetDeathTime() != 0) then
		character:SetDeathTime(0)
	end
end

function PLUGIN:CharacterPreSave(character)
	self:UpdateDeathTime(character)
end

-- The ones that are loaded can be newer than their row in the database.
function PLUGIN:CreateEntry(row)
	local id = tonumber(row.id)
	local character = ix.char.loaded[id]
	local faction = ix.faction.teams[row.faction]
	local deathTime = tonumber(row.death_time) or 0
	local entry = {
		id = id,
		name = row.name,
		faction = faction and faction.index or 0,
		experience = tonumber(row.experience) or 0,
		playerKills = tonumber(row.player_kills) or 0,
		npcKills = tonumber(row.npc_kills) or 0,
		-- decoding the data of every character would take a lot longer
		bDead = tostring(row.data):find('"banned":true', 1, true) != nil
	}

	if (character) then
		self:UpdateDeathTime(character)

		entry.name = character:GetName()
		entry.faction = character:GetFaction()
		entry.experience = character:GetExperience()
		entry.playerKills = character:GetPlayerKills()
		entry.npcKills = character:GetNpcKills()
		entry.bDead = character:GetData("banned") == true
		deathTime = character:GetDeathTime()
	end

	entry.level = self:GetLevelFromExperience(entry.experience)
	entry.kills = entry.playerKills + entry.npcKills

	local createTime = tonumber(row.create_time) or os.time()

	if (!entry.bDead) then
		entry.survived = math.max(os.time() - createTime, 0)
	elseif (deathTime > 0) then
		entry.survived = math.max(deathTime - createTime, 0)
	else
		-- died before this plugin existed, nobody knows when
		entry.survived = -1
	end

	return entry
end

function PLUGIN:GetLeaderboard(callback)
	if (self.leaderboard and self.leaderboard.time + CACHE_TIME > RealTime()) then
		callback(self.leaderboard)
		return
	end

	local query = mysql:Select("ix_characters")
		query:Select("id")
		query:Select("name")
		query:Select("faction")
		query:Select("create_time")
		query:Select("death_time")
		query:Select("experience")
		query:Select("player_kills")
		query:Select("npc_kills")
		query:Select("data")
		query:Where("schema", Schema.folder)
		query:Callback(function(result)
			local entries = {}

			for _, row in ipairs(result or {}) do
				entries[#entries + 1] = self:CreateEntry(row)
			end

			self.leaderboard = {time = RealTime(), entries = entries, sorted = {}}
			callback(self.leaderboard)
		end)
	query:Execute()
end

function PLUGIN:GetSortedEntries(leaderboard, sort)
	local sorted = leaderboard.sorted[sort]

	if (!sorted) then
		-- shows more than the level does
		local key = sort == "level" and "experience" or sort

		sorted = table.Add({}, leaderboard.entries)
		table.sort(sorted, function(a, b)
			if (a[key] != b[key]) then
				return a[key] > b[key]
			elseif (a.experience != b.experience) then
				return a.experience > b.experience
			end

			return a.id < b.id
		end)

		leaderboard.sorted[sort] = sorted
	end

	return sorted
end

function PLUGIN:SendLeaderboard(client, leaderboard, sortIndex, page)
	local entries = self:GetSortedEntries(leaderboard, self.sorts[sortIndex])
	local pages = math.max(math.ceil(#entries / PAGE_SIZE), 1)
	page = math.Clamp(page, 1, pages)

	local character = client:GetCharacter()
	local ownID = character and character:GetID()
	local ownRank = 0

	for rank, entry in ipairs(entries) do
		if (entry.id == ownID) then
			ownRank = rank
			break
		end
	end

	local bHideStrangers = ix.config.Get("leaderboardHideStrangers", false)
	local first = (page - 1) * PAGE_SIZE + 1
	local last = math.min(page * PAGE_SIZE, #entries)

	net.Start("ixLeaderboard")
		net.WriteUInt(sortIndex, 3)
		net.WriteUInt(page, 16)
		net.WriteUInt(pages, 16)
		net.WriteUInt(ownRank, 32)
		net.WriteUInt(math.max(last - first + 1, 0), 8)

		for rank = first, last do
			local entry = entries[rank]
			local bKnown = !bHideStrangers or (character and hook.Run("IsCharacterRecognized", character, entry.id))

			net.WriteUInt(rank, 32)
			net.WriteString(bKnown and entry.name or "")
			net.WriteUInt(entry.faction, 8)
			net.WriteUInt(entry.level, 16)
			net.WriteInt(entry.survived, 32)
			net.WriteUInt(entry.playerKills, 32)
			net.WriteUInt(entry.npcKills, 32)
			net.WriteBool(entry.bDead)
			net.WriteBool(entry.id == ownID)
		end
	net.Send(client)
end

net.Receive("ixLeaderboard", function(length, client)
	if (!ix.config.Get("leaderboardEnabled", false)) then return end
	if ((client.ixNextLeaderboard or 0) > RealTime()) then return end
	client.ixNextLeaderboard = RealTime() + 0.1

	local sortIndex = net.ReadUInt(3)
	local page = net.ReadUInt(16)

	if (!PLUGIN.sorts[sortIndex]) then return end

	PLUGIN:GetLeaderboard(function(leaderboard)
		if (IsValid(client)) then
			PLUGIN:SendLeaderboard(client, leaderboard, sortIndex, page)
		end
	end)
end)
