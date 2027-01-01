local PLUGIN = PLUGIN

util.AddNetworkString("ixLockpickStart")
util.AddNetworkString("ixLockpickTry")
util.AddNetworkString("ixLockpickResult")

local INSERT_SOUND = "buttons/lever7.wav"
local MIN_DIFFERENCE = 5 -- how far the switches are from the solution in the beginning, all of them together

ix.log.AddType("lockpickStart", function(client, lockID)
	return string.format("%s started to pick door lock #%s.", client:Name(), lockID)
end, FLAG_WARNING)

ix.log.AddType("lockpickOpen", function(client, lockID, tries)
	return string.format("%s picked door lock #%s after %s tries.", client:Name(), lockID, tries)
end, FLAG_WARNING)

-- The right switches for every lock. The client never gets these, and it's the same lock until the next restart
PLUGIN.solutions = PLUGIN.solutions or {}

function PLUGIN:GetSolution(lockID)
	if (self.solutions[lockID]) then
		return self.solutions[lockID]
	end

	local solution, difference

	repeat
		solution, difference = {}, 0

		for i = 1, self.pins do
			solution[i] = math.random(0, self.steps - 1)
			difference = difference + math.abs(solution[i] - self.startStep)
		end
	until (difference >= MIN_DIFFERENCE)

	self.solutions[lockID] = solution

	return solution
end

function PLUGIN:StartPicking(client, lock)
	if (!client:GetCharacter() or !client:GetCharacter():GetInventory():HasItem("lockpicker")) then
		client:NotifyLocalized("lockpickNone")
		return
	elseif (!self:CanPick(client, lock)) then
		return
	end

	client.ixLockpick = {lock = lock, character = client:GetCharacter(), tries = 0, next = 0}
	ix.log.Add(client, "lockpickStart", lock:GetLockID())

	net.Start("ixLockpickStart")
		net.WriteEntity(lock)
	net.Send(client)
end

net.Receive("ixLockpickTry", function(_, client)
	local session = client.ixLockpick
	local switches = {}

	for i = 1, PLUGIN.pins do
		switches[i] = net.ReadUInt(3)

		if (switches[i] >= PLUGIN.steps) then return end
	end

	if (!session or session.next > CurTime() or session.character != client:GetCharacter() or
		!PLUGIN:CanPick(client, session.lock)) then
		return
	end

	-- a bit less than the client waits, the connection isn't always equally fast
	session.next = CurTime() + PLUGIN.insertTime * 0.8
	session.tries = session.tries + 1

	local lock = session.lock
	local solution = PLUGIN:GetSolution(lock:GetLockID())
	local offsets, bFits = {}, true

	for i = 1, PLUGIN.pins do
		offsets[i] = PLUGIN:GetTooth(switches, i) - PLUGIN:GetTooth(solution, i)
		bFits = bFits and offsets[i] == 0
	end

	lock:EmitSound(INSERT_SOUND, 55, 140)

	net.Start("ixLockpickResult")
		net.WriteBool(bFits)

		for i = 1, PLUGIN.pins do
			net.WriteInt(offsets[i], 6)
		end
	net.Send(client)

	if (!bFits) then return end

	client.ixLockpick = nil

	-- the key has to be all the way in before it can turn
	timer.Simple(PLUGIN.insertTime, function()
		if (!IsValid(client) or !PLUGIN:CanPick(client, lock)) then return end

		lock:Toggle(client)
		client:NotifyLocalized("lockpickOpen")
		ix.log.Add(client, "lockpickOpen", lock:GetLockID(), session.tries)
	end)
end)
