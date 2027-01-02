local PLUGIN = PLUGIN

local OLD_CAMERA_MODEL = "models/props/cs_assault/camera.mdl" -- what cameras used before they had their own model

util.AddNetworkString("ixTerminalState")
util.AddNetworkString("ixTerminalClose")
util.AddNetworkString("ixTerminalAction")

local ACTION_DELAY = 0.1
local INSERT_SOUND = "eternalis/items/musicbox/cassette_insert.wav"
local EJECT_SOUND = "eternalis/items/musicbox/cassette_eject.wav"

-- Which terminal each player has open right now
PLUGIN.users = PLUGIN.users or {}
PLUGIN.lastID = PLUGIN.lastID or 0

ix.log.AddType("terminalInsert", function(client, name, terminal)
	return string.format("%s inserted \"%s\" into %s.", client:Name(), name, terminal)
end)

ix.log.AddType("terminalEject", function(client, name, terminal)
	return string.format("%s ejected \"%s\" from %s.", client:Name(), name, terminal)
end)

-- Terminals keep this number for as long as they exist, so messages still find them after a restart or a new name.
function PLUGIN:GetNewID()
	self.lastID = self.lastID + 1

	return self.lastID
end

function PLUGIN:GetNewLabel(entity, name)
	local highest = 0

	for _, other in ipairs(ents.FindByClass(entity:GetClass())) do
		if (other != entity) then
			highest = math.max(highest, tonumber(other:GetLabel():match("(%d+)$")) or 0)
		end
	end

	return string.format("%s %02d", name, highest + 1)
end

function PLUGIN:GetProgram(terminal)
	local item = terminal.diskette and ix.item.list[terminal.diskette.id]

	return item and self.programs[item.program], item
end

function PLUGIN:CanUseTerminal(client, terminal)
	if (!IsValid(terminal) or terminal:GetClass() != "ix_terminal" or !client:GetCharacter() or !client:Alive()
	or client:IsRestricted() or client.kahsDowned or !self:HasPower(terminal)) then
		return false
	end

	local position = client:EyePos()

	return terminal:NearestPoint(position):DistToSqr(position) <= self.useDistance * self.useDistance
end

function PLUGIN:SendTerminalState(client, terminal)
	local program = self:GetProgram(terminal)

	net.Start("ixTerminalState")
		net.WriteEntity(terminal)
		net.WriteTable({
			program = program and program.uniqueID,
			diskette = terminal.diskette and terminal.diskette.id, -- also when that item doesn't exist anymore
			state = program and program.GetState(terminal, client)
		})
	net.Send(client)
end

function PLUGIN:OpenTerminal(client, terminal)
	if (!self:CanUseTerminal(client, terminal)) then return end

	if (self.users[client] and self.users[client] != terminal) then
		self:CloseTerminal(client)
	end

	self.users[client] = terminal
	self:SendTerminalState(client, terminal)
end

function PLUGIN:CloseTerminal(client)
	if (!self.users[client]) then return end

	self.users[client] = nil

	if (IsValid(client)) then
		self:StopWatching(client)

		net.Start("ixTerminalClose")
		net.Send(client)
	end
end

function PLUGIN:RefreshTerminal(terminal)
	for client, other in pairs(self.users) do
		if (other == terminal and IsValid(client)) then
			self:SendTerminalState(client, terminal)
		end
	end
end

function PLUGIN:RefreshProgram(uniqueID)
	for client, terminal in pairs(self.users) do
		if (!IsValid(client) or !IsValid(terminal)) then continue end

		local program = self:GetProgram(terminal)

		if (program and program.uniqueID == uniqueID) then
			self:SendTerminalState(client, terminal)
		end
	end
end

function PLUGIN:RefreshAll()
	for client, terminal in pairs(self.users) do
		if (IsValid(client) and IsValid(terminal)) then
			self:SendTerminalState(client, terminal)
		end
	end
end

-- The terminal remembers which diskette it holds and what is written on it instead of keeping the item, the same way the
-- music player keeps its cassette. Item entities and inventories would be lost in a map cleanup.
function PLUGIN:InsertDiskette(client, terminal, itemID)
	local item = client:GetCharacter():GetInventory():GetItemByID(itemID)

	if (!item or !item.program or !self.programs[item.program]) then return end

	local diskette = {id = item.uniqueID, data = table.Copy(item.data or {})}

	if (item:Remove() == false) then return end

	-- The drive only has room for one, so the one inside comes out first
	self:EjectDiskette(client, terminal)

	terminal:SetStoredDiskette(diskette)
	terminal:EmitSound(INSERT_SOUND, 60)

	ix.log.Add(client, "terminalInsert", item.name, terminal:GetLabel())
	self:SaveData()
end

function PLUGIN:EjectDiskette(client, terminal)
	local diskette = terminal.diskette

	if (!diskette) then return end

	local program, item = self:GetProgram(terminal)

	if (program and program.OnEject) then
		program.OnEject(terminal)
	end

	terminal:SetStoredDiskette(nil)
	terminal:EmitSound(EJECT_SOUND, 60)

	if (item) then
		if (!client:GetCharacter():GetInventory():Add(diskette.id, 1, diskette.data)) then
			ix.item.Spawn(diskette.id, client:GetItemDropPos(), nil, nil, diskette.data)
		end

		ix.log.Add(client, "terminalEject", item.name, terminal:GetLabel())
	else
		-- There is nothing to give back, but the drive must not stay blocked
		client:NotifyLocalized("terminalDestroyed")
		ix.log.Add(client, "terminalEject", diskette.id, terminal:GetLabel())
	end

	self:SaveData()
end

net.Receive("ixTerminalAction", function(_, client)
	local terminal = net.ReadEntity()
	local action = net.ReadString()
	local a, b = net.ReadString(), net.ReadString()

	if (action == "close") then
		-- They may already have opened another one
		if (PLUGIN.users[client] == terminal) then
			PLUGIN:CloseTerminal(client)
		end

		return
	end

	-- Leaving a camera can't be lost to the delay, or they would stay stuck in it
	if (action == "stopWatching") then
		PLUGIN:StopWatching(client)
		return
	end

	if (PLUGIN.users[client] != terminal or !PLUGIN:CanUseTerminal(client, terminal)) then return end

	local program = PLUGIN:GetProgram(terminal)

	if (!program or !program.bNoDelay) then
		if ((client.ixNextTerminalAction or 0) > CurTime()) then return end

		client.ixNextTerminalAction = CurTime() + ACTION_DELAY
	end

	if (action == "insert") then
		PLUGIN:InsertDiskette(client, terminal, tonumber(a))
	elseif (action == "eject") then
		PLUGIN:EjectDiskette(client, terminal)
	else
		local callback = program and program.actions[action]

		if (!callback or callback(terminal, client, a, b) == false) then return end
	end

	PLUGIN:RefreshTerminal(terminal)
end)

timer.Create("ixTerminals", 0.5, 0, function()
	for client, terminal in pairs(PLUGIN.users) do
		if (!IsValid(client)) then
			PLUGIN.users[client] = nil
		elseif (!PLUGIN:CanUseTerminal(client, terminal)) then
			PLUGIN:CloseTerminal(client)
		else
			PLUGIN:UpdateWatching(client)
		end
	end

	PLUGIN:CheckNewMessages()
end)

function PLUGIN:PlayerDisconnected(client)
	self.users[client] = nil
end

function PLUGIN:PlayerDeath(client)
	self:CloseTerminal(client)
end

function PLUGIN:PrePlayerLoadedCharacter(client)
	self:CloseTerminal(client)
end

-- From the electrical department
function PLUGIN:EntityPowerChanged(entity, bPowered)
	if (entity:GetClass() == "ix_security_camera") then
		self:RefreshProgram("cameras")
	elseif (entity:GetClass() == "ix_terminal" and !bPowered) then
		entity:StopMusic()
	end
end

function PLUGIN:PhysgunDrop(client, entity)
	if (entity:GetClass() != "ix_terminal" and entity:GetClass() != "ix_security_camera") then return end

	local physics = entity:GetPhysicsObject()

	if (IsValid(physics)) then
		physics:EnableMotion(false)
	end
end

function PLUGIN:SaveData()
	-- Saving before everything is loaded would overwrite it with nothing
	if (!self.bLoaded) then return end

	local data = {lastID = self.lastID, messages = self.messages, terminals = {}, cameras = {}}

	for _, entity in ipairs(ents.FindByClass("ix_terminal")) do
		data.terminals[#data.terminals + 1] = {
			model = entity:GetModel(),
			pos = entity:GetPos(),
			angles = entity:GetAngles(),
			label = entity:GetLabel(),
			id = entity.terminalID,
			diskette = entity.diskette,
			volume = entity.musicVolume
		}
	end

	for _, entity in ipairs(ents.FindByClass("ix_security_camera")) do
		data.cameras[#data.cameras + 1] = {
			model = entity:GetModel(),
			pos = entity:GetPos(),
			angles = entity:GetAngles(),
			label = entity:GetLabel(),
			zone = entity:GetZone(),
			bBroken = entity:GetBroken()
		}
	end

	self:SetData(data)
end

function PLUGIN:LoadData()
	local data = self:GetData({})

	self.lastID = data.lastID or 0
	self.messages = data.messages or {}
	self.lastMessages = nil

	for _, info in ipairs(data.terminals or {}) do
		local entity = ents.Create("ix_terminal")

		if (!IsValid(entity)) then continue end

		entity.savedModel = info.model
		entity.terminalID = info.id
		entity:SetPos(info.pos)
		entity:SetAngles(info.angles)
		entity:Spawn()
		entity:SetLabel(info.label or "")
		entity.musicVolume = info.volume
		entity:SetStoredDiskette(info.diskette)
	end

	local model = ix.config.Get("cameraModel")
	local turn = self:GetCameraView(model).wallAngles - self:GetCameraView(OLD_CAMERA_MODEL).wallAngles

	for _, info in ipairs(data.cameras or {}) do
		if (info.model == OLD_CAMERA_MODEL) then
			info.model = model
			info.angles = info.angles + turn
		end

		local entity = ents.Create("ix_security_camera")

		if (!IsValid(entity)) then continue end

		entity.savedModel = info.model
		entity:SetPos(info.pos)
		entity:SetAngles(info.angles)
		entity:Spawn()
		entity:SetLabel(info.label or "")
		entity:SetZone(info.zone or "")
		entity:SetBroken(info.bBroken or false)
	end

	self.bLoaded = true
end
