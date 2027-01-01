local PLUGIN = PLUGIN

util.AddNetworkString("ixCommTerminalOpen")
util.AddNetworkString("ixCommTerminalClose")
util.AddNetworkString("ixCommTerminalSend")
util.AddNetworkString("ixCommTerminalDepartment")

local MAX_STORED = 200
local MAX_SENT = 30
local SEND_DELAY = 3
local MESSAGE_SOUND = "buttons/button14.wav"

PLUGIN.messages = PLUGIN.messages or {}

-- Players who have a terminal open right now, so new messages show up for them
PLUGIN.terminalUsers = PLUGIN.terminalUsers or {}

ix.log.AddType("commMessage", function(client, department, text)
	return string.format("%s sent a terminal message to %s: %s", client:Name(), department, text)
end)

function PLUGIN:CanReadTerminal(client, terminal)
	local character = client:GetCharacter()

	return character != nil and (client:IsStaff() or self:GetDepartment(character) == terminal:GetDepartment())
end

-- What the electrical department sees on its terminals
function PLUGIN:GetGridReport()
	local report = {
		supply = math.Round(self.supply or 0),
		demand = math.Round(self.demand or 0),
		reactors = {},
		batteries = {},
		junctions = {},
		wires = {}
	}

	for _, entity in ipairs(self.nodes) do
		if (!IsValid(entity)) then continue end

		local info = {name = self:GetNodeName(entity)}

		if (entity.bWoodGenerator) then
			info.output = math.Round(entity:GetOutput())
			info.temperature = math.Round(entity:GetTemperature())
			info.fuel = math.Round(entity:GetWood() / self.woodCapacity * 100)
			info.ash = math.Round(entity:GetAsh())
			table.insert(report.reactors, info)
		elseif (entity.powerKind == "reactor") then
			local fuel = 0

			for i = 1, self.rodSlots do
				fuel = fuel + math.max(0, entity:GetFuel(i))
			end

			info.output = math.Round(entity:GetOutput())
			info.temperature = math.Round(entity:GetTemperature())
			info.fuel = math.Round(entity.bGasReactor and entity:GetGasLeft() / math.max(1, entity:GetGasCapacity()) * 100
				or fuel / self.rodSlots)
			info.condition = math.Round(entity:GetCondition())
			table.insert(report.reactors, info)
		elseif (entity.powerKind == "battery") then
			info.charge = math.Round(entity:GetCharge() / ix.config.Get("electricalBatteryCapacity") * 100)
			info.condition = math.Round(entity:GetCondition())
			table.insert(report.batteries, info)
		elseif (entity.powerKind == "junction" and !entity:GetNetVar("powered", false)) then
			info.fault = entity:GetFault()
			info.bSwitchedOff = !entity:GetEnabled()
			table.insert(report.junctions, info)
		end
	end

	for _, wire in pairs(self.wires) do
		if (wire.broken and IsValid(wire.a) and IsValid(wire.b)) then
			table.insert(report.wires, {self:GetNodeName(wire.a), self:GetNodeName(wire.b)})
		end
	end

	return report
end

function PLUGIN:SendTerminal(client, terminal)
	local bCanRead = self:CanReadTerminal(client, terminal)
	local department = terminal:GetDepartment()
	local info = {bCanRead = bCanRead, messages = {}}

	if (bCanRead) then
		-- Newest first
		for i = #self.messages, 1, -1 do
			local message = self.messages[i]

			if (message.to == department or message.from == department) then
				info.messages[#info.messages + 1] = message

				if (#info.messages >= MAX_SENT) then break end
			end
		end

		if (department == self.department) then
			info.grid = self:GetGridReport()
		end

		-- Other departments add what their terminals show, as {phrase = , arguments = {}, bAlert = , bTitle = }
		info.report = {}
		hook.Run("BuildTerminalReport", department, info.report)
	end

	net.Start("ixCommTerminalOpen")
		net.WriteEntity(terminal)
		net.WriteTable(info)
	net.Send(client)
end

function PLUGIN:OpenTerminal(client, terminal)
	if (!client:GetCharacter()) then return end

	self.terminalUsers[client] = terminal
	self:SendTerminal(client, terminal)
end

function PLUGIN:AddMessage(message)
	message.time = os.time()
	self.messages[#self.messages + 1] = message

	if (#self.messages > MAX_STORED) then
		table.remove(self.messages, 1)
	end

	for _, terminal in ipairs(ents.FindByClass("ix_comm_terminal")) do
		if (terminal:GetDepartment() == message.to and self:IsPowered(terminal)) then
			terminal:EmitSound(MESSAGE_SOUND, 65)
		end
	end

	for client, terminal in pairs(self.terminalUsers) do
		if (!IsValid(client) or !IsValid(terminal) or !self:IsInReach(client, terminal)) then
			self.terminalUsers[client] = nil
		elseif (self:IsPowered(terminal) and (terminal:GetDepartment() == message.to
		or terminal:GetDepartment() == message.from)) then
			self:SendTerminal(client, terminal)
		end
	end
end

-- Automatic messages are stored as phrases, so everyone reads them in their own language.
function PLUGIN:Alert(phrase, ...)
	self:AddMessage({to = self.department, phrase = phrase, arguments = {...}})
end

local function CanUse(client, terminal)
	return IsValid(terminal) and terminal:GetClass() == "ix_comm_terminal" and client:GetCharacter() and client:Alive()
		and !client:IsRestricted() and PLUGIN:IsPowered(terminal) and PLUGIN:IsInReach(client, terminal)
end

net.Receive("ixCommTerminalSend", function(_, client)
	local terminal = net.ReadEntity()
	local department = net.ReadString()
	local text = string.Trim(net.ReadString()):utf8sub(1, PLUGIN.maxMessageLength)

	if (!CanUse(client, terminal) or !SH_DEPARTMENTS[department] or text == ""
	or (client.ixNextCommMessage or 0) > CurTime()) then
		client:NotifyLocalized("powerNotNow")
		return
	end

	client.ixNextCommMessage = CurTime() + SEND_DELAY

	local character = client:GetCharacter()
	local jobs = ix.plugin.Get("maya_jobs_system")

	PLUGIN:AddMessage({
		to = department,
		from = PLUGIN:GetDepartment(character),
		author = character:GetName(),
		job = jobs:GetJobTitle(character, true),
		text = text
	})

	client:NotifyLocalized("commSent")
	ix.log.Add(client, "commMessage", SH_DEPARTMENTS[department].name, text)
end)

net.Receive("ixCommTerminalDepartment", function(_, client)
	local terminal = net.ReadEntity()
	local department = net.ReadString()

	if (!client:IsStaff() or !CanUse(client, terminal) or !SH_DEPARTMENTS[department]) then return end

	terminal:SetDepartment(department)
	PLUGIN:SendTerminal(client, terminal)
end)

net.Receive("ixCommTerminalClose", function(_, client)
	local terminal = net.ReadEntity()

	-- They may already have opened another one
	if (PLUGIN.terminalUsers[client] == terminal) then
		PLUGIN.terminalUsers[client] = nil
	end
end)

function PLUGIN:PlayerDisconnected(client)
	self.terminalUsers[client] = nil
end
