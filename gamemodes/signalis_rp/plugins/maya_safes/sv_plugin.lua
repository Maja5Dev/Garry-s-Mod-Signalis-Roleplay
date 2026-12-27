local PLUGIN = PLUGIN

util.AddNetworkString("ixSafeOpen")
util.AddNetworkString("ixSafeTry")
util.AddNetworkString("ixSafeSet")
util.AddNetworkString("ixSafeResult")

local OPEN_SOUND = "doors/handle_pushbar_locked1.wav"
local LOCKED_SOUND = "doors/default_locked.wav"
local USE_DISTANCE = 128 * 128
local TRY_DELAY = 1
local CHANGE_TIME = 120 -- how long someone has to pick a new combination after dialing the old one

ix.log.AddType("safeOpen", function(client, id)
	return string.format("%s opened safe #%s.", client:Name(), id)
end)

ix.log.AddType("safeWrong", function(client, id)
	return string.format("%s tried a wrong combination on safe #%s.", client:Name(), id)
end, FLAG_WARNING)

ix.log.AddType("safeSet", function(client, id, bRemoved)
	return string.format("%s %s the combination of safe #%s.", client:Name(), bRemoved and "removed" or "set", id)
end)

ix.log.AddType("safeReset", function(client, id)
	return string.format("%s removed the combination of safe #%s as an admin.", client:Name(), id)
end, FLAG_WARNING)

-- Combinations are sent and compared as text like "12-3-39". Returns nothing if a number isn't on the dial.
local function ReadCombination()
	local numbers = {}

	for i = 1, PLUGIN.combinationLength do
		numbers[i] = net.ReadUInt(6)
	end

	for _, number in ipairs(numbers) do
		if (number >= PLUGIN.dialNumbers) then return end
	end

	return table.concat(numbers, "-")
end

local function CanUse(client, safe)
	if (!IsValid(safe) or safe:GetClass() != "ix_safe" or !client:GetCharacter() or !client:Alive()) then
		return false
	end

	if (client:EyePos():DistToSqr(safe:WorldSpaceCenter()) > USE_DISTANCE) then
		client:NotifyLocalized("safeTooFar")
		return false
	end

	return true
end

local function SendResult(client, bSuccess)
	net.Start("ixSafeResult")
		net.WriteBool(bSuccess)
	net.Send(client)
end

function PLUGIN:OpenLock(client, safe, bSetting)
	net.Start("ixSafeOpen")
		net.WriteEntity(safe)
		net.WriteBool(bSetting or false)
	net.Send(client)
end

function PLUGIN:SetCombination(safe, combination)
	safe.combination = combination
	safe.attempts = {}
	safe.changers = {}
	safe:SetHasCombination(combination != nil)

	self:SaveSafes()
end

function PLUGIN:CreateInventory(safe)
	ix.inventory.New(0, "safe", function(inventory)
		if (!IsValid(safe)) then return end

		self:SetupInventory(safe, inventory)
		self:SaveSafes()
	end)
end

function PLUGIN:SetupInventory(safe, inventory)
	-- Same as the containers plugin, so bags can't be put inside
	inventory.vars.isBag = true
	inventory.vars.isContainer = true

	safe.inventoryID = inventory:GetID()
end

function PLUGIN:OpenInventory(client, safe)
	local inventory = safe:GetInventory()

	if (!inventory) then return end

	ix.storage.Open(client, inventory, {
		name = L("safe", client),
		entity = safe,
		OnPlayerOpen = function(opener)
			safe:EmitSound(OPEN_SOUND, 65)
			ix.log.Add(opener, "safeOpen", safe.inventoryID)
		end
	})
end

-- Wrong tries are counted for each player, so nobody can jam a safe for its owner.
function PLUGIN:TryCombination(client, safe, combination)
	if (!safe.combination) then
		return true
	end

	local steamID = client:SteamID64()
	local attempts = safe.attempts[steamID] or {count = 0, jammedUntil = 0}
	safe.attempts[steamID] = attempts

	if (attempts.jammedUntil > CurTime()) then
		client:NotifyLocalized("safeJammed", string.NiceTime(attempts.jammedUntil - CurTime()))
		return false
	end

	if (combination == safe.combination) then
		safe.attempts[steamID] = nil
		return true
	end

	attempts.count = attempts.count + 1

	if (attempts.count >= ix.config.Get("safeMaxAttempts")) then
		attempts.count = 0
		attempts.jammedUntil = CurTime() + ix.config.Get("safeJamTime")
	end

	client:NotifyLocalized("safeWrong")
	ix.log.Add(client, "safeWrong", safe.inventoryID)

	return false
end

net.Receive("ixSafeTry", function(_, client)
	local safe = net.ReadEntity()
	local bChange = net.ReadBool()
	local combination = ReadCombination()

	if ((client.ixNextSafeTry or 0) > CurTime()) then
		SendResult(client, false)
		return
	end

	client.ixNextSafeTry = CurTime() + TRY_DELAY

	if (!CanUse(client, safe)) then
		SendResult(client, false)
		return
	end

	if (!PLUGIN:TryCombination(client, safe, combination)) then
		safe:EmitSound(LOCKED_SOUND, 65)
		SendResult(client, false)
		return
	end

	if (bChange) then
		safe.changers[client] = CurTime() + CHANGE_TIME
		PLUGIN:OpenLock(client, safe, true)
	else
		SendResult(client, true)
		PLUGIN:OpenInventory(client, safe)
	end
end)

net.Receive("ixSafeSet", function(_, client)
	local safe = net.ReadEntity()
	local bRemove = net.ReadBool()
	local combination = !bRemove and ReadCombination() or nil

	if (!CanUse(client, safe) or (!bRemove and !combination)) then
		SendResult(client, false)
		return
	end

	-- Anyone can claim a safe that has no combination, otherwise they have to have dialed the old one
	if (safe.combination and (safe.changers[client] or 0) < CurTime()) then
		client:NotifyLocalized("safeCannotSet")
		SendResult(client, false)
		return
	end

	PLUGIN:SetCombination(safe, combination)
	SendResult(client, true)
	ix.log.Add(client, "safeSet", safe.inventoryID, bRemove)

	if (combination) then
		client:NotifyLocalized("safeCombinationSet", combination)
	else
		client:NotifyLocalized("safeCombinationRemoved")
	end
end)

function PLUGIN:SaveSafes()
	-- Before the saved safes are loaded, or once the map is shutting down, this could overwrite them with nothing
	if (!self.bLoaded or ix.shuttingDown) then return end

	local data = {}

	for _, safe in ipairs(ents.FindByClass("ix_safe")) do
		if (safe.inventoryID and !safe.bRemoving) then
			data[#data + 1] = {
				pos = safe:GetPos(),
				angles = safe:GetAngles(),
				model = safe:GetModel(),
				inventoryID = safe.inventoryID,
				combination = safe.combination,
				money = safe:GetMoney()
			}
		end
	end

	self:SetData(data)
end

function PLUGIN:SaveData()
	self:SaveSafes()
end

-- Cleaning up the map removes every safe and then loads them again, so their items have to stay in the database.
function PLUGIN:PreCleanupMap()
	self:SaveSafes()

	for _, safe in ipairs(ents.FindByClass("ix_safe")) do
		safe.ixIsSafe = true
	end
end

function PLUGIN:LoadData()
	for _, info in ipairs(self:GetData({})) do
		local safe = ents.Create("ix_safe")

		if (!IsValid(safe)) then continue end

		safe.savedModel = info.model
		safe.inventoryID = info.inventoryID
		safe.combination = info.combination
		safe.money = info.money
		safe:SetPos(info.pos)
		safe:SetAngles(info.angles)
		safe:Spawn()

		ix.inventory.Restore(info.inventoryID, self.inventoryWidth, self.inventoryHeight, function(inventory)
			if (IsValid(safe)) then
				self:SetupInventory(safe, inventory)
			end
		end)
	end

	self.bLoaded = true
end
