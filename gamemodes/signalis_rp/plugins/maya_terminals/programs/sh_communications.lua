local PLUGIN = PLUGIN

-- Messages go either to a department, which its workers can read on any terminal that runs this program, or to one
-- terminal, where anyone who uses it can read them. Those only say which terminal they came from, not who wrote them.
local PROGRAM = {name = "terminalProgramComms"}

local MAX_LENGTH = 300
local TERMINAL_PREFIX = "terminal:"

if (SERVER) then
	local MAX_STORED = 200
	local MAX_SENT = 40
	local SEND_DELAY = 3
	local MESSAGE_SOUND = "buttons/button14.wav"

	PLUGIN.messages = PLUGIN.messages or {}

	ix.log.AddType("terminalMessage", function(client, terminal, recipient, text)
		return string.format("%s sent a message from %s to %s: %s", client:Name(), terminal, recipient, text)
	end)

	local function GetElectrical()
		local electrical = ix.plugin.Get("electrical_department")

		return electrical and electrical.messages and electrical.AddMessage and electrical
	end

	-- The communication terminals of the electrical department have department messages of their own. If the server has
	-- them, both kinds of terminal share those.
	local function GetStores()
		local electrical = GetElectrical()

		return {PLUGIN.messages, electrical and electrical.messages}
	end

	local function AddMessage(message)
		local electrical = GetElectrical()

		if (SH_DEPARTMENTS[message.to] and electrical) then
			electrical:AddMessage(message)
			return
		end

		message.time = os.time()
		table.insert(PLUGIN.messages, message)

		if (#PLUGIN.messages > MAX_STORED) then
			table.remove(PLUGIN.messages, 1)
		end
	end

	local function CanRead(message, address, department)
		return message.to == address or message.from == address
			or department != nil and (message.to == department or message.from == department)
	end

	function PROGRAM.GetState(terminal, client)
		local address = TERMINAL_PREFIX .. terminal.terminalID
		local department = PLUGIN:GetDepartmentOf(client:GetCharacter())
		local state = {address = address, department = department, terminals = {}, messages = {}}

		for _, other in ipairs(ents.FindByClass("ix_terminal")) do
			state.terminals[TERMINAL_PREFIX .. other.terminalID] = other:GetLabel()
		end

		for _, messages in pairs(GetStores()) do
			local count = 0

			for i = #messages, 1, -1 do
				if (CanRead(messages[i], address, department)) then
					state.messages[#state.messages + 1] = messages[i]
					count = count + 1

					if (count >= MAX_SENT) then break end
				end
			end
		end

		table.sort(state.messages, function(a, b)
			return a.time > b.time
		end)

		for i = #state.messages, MAX_SENT + 1, -1 do
			state.messages[i] = nil
		end

		return state
	end

	local function FindTerminal(address)
		for _, terminal in ipairs(ents.FindByClass("ix_terminal")) do
			if (TERMINAL_PREFIX .. terminal.terminalID == address) then
				return terminal
			end
		end
	end

	PROGRAM.actions = {
		send = function(terminal, client, recipient, text)
			text = string.Trim((text:gsub("%c", " "))):utf8sub(1, MAX_LENGTH)

			local department = SH_DEPARTMENTS[recipient]
			local target = !department and FindTerminal(recipient)

			if (text == "" or (!department and !target)) then return end

			if ((client.ixNextTerminalMessage or 0) > CurTime()) then
				client:NotifyLocalized("commsWait")
				return
			end

			client.ixNextTerminalMessage = CurTime() + SEND_DELAY

			local character = client:GetCharacter()
			local message = {to = recipient, text = text}

			if (department) then
				local jobs = ix.plugin.Get("maya_jobs_system")

				message.from = PLUGIN:GetDepartmentOf(character)
				message.author = character:GetName()
				message.job = jobs and jobs:GetJobTitle(character, true)
			else
				message.from = TERMINAL_PREFIX .. terminal.terminalID
			end

			AddMessage(message)
			client:NotifyLocalized("commsSent")
			ix.log.Add(client, "terminalMessage", terminal:GetLabel(), department and department.name or target:GetLabel(), text)
		end
	}

	-- Compares the newest messages with the ones from last time, which also catches the ones that were sent from the
	-- terminals of the electrical department.
	function PLUGIN:CheckNewMessages()
		if (!self.bLoaded) then return end

		local lastMessages = self.lastMessages
		local bNew = false
		local recipients = {}

		self.lastMessages = {}

		for key, messages in pairs(GetStores()) do
			self.lastMessages[key] = messages[#messages] or false

			-- Nothing to compare with right after a restart
			if (!lastMessages or lastMessages[key] == nil) then continue end

			for i = #messages, 1, -1 do
				if (messages[i] == lastMessages[key]) then break end

				bNew = true

				-- Automatic alerts are too frequent to beep everywhere
				if (!messages[i].phrase) then
					recipients[messages[i].to] = true
				end
			end
		end

		if (!bNew) then return end

		local bDepartment = false

		for recipient in pairs(recipients) do
			bDepartment = bDepartment or SH_DEPARTMENTS[recipient] != nil
		end

		for _, terminal in ipairs(ents.FindByClass("ix_terminal")) do
			if (self:GetProgram(terminal) == PROGRAM and self:HasPower(terminal)
			and (bDepartment or recipients[TERMINAL_PREFIX .. terminal.terminalID])) then
				terminal:EmitSound(MESSAGE_SOUND, 60)
			end
		end

		self:RefreshProgram("communications")
	end
else
	local function GetAddressName(state, address)
		if (!address) then
			return L("commsNoDepartment")
		end

		local department = SH_DEPARTMENTS[address]

		return department and department.name or state.terminals[address] or L("commsUnknown")
	end

	local function GetAuthor(state, message)
		if (message.phrase) then
			return L("commsAutomatic")
		elseif (message.author) then
			return string.format("%s (%s)", message.author, message.job or GetAddressName(state, message.from))
		end

		return GetAddressName(state, message.from)
	end

	local function UpdateRecipients(panel, state)
		local signature = util.TableToJSON(state.terminals)

		-- Filling it again would close the menu while someone is choosing
		if (panel.signature == signature) then return end

		local _, selected = panel.recipient:GetSelected()

		panel.signature = signature
		panel.recipient:Clear()
		panel.recipient:SetValue(L("commsRecipient"))

		for id, department in SortedPairsByMemberValue(SH_DEPARTMENTS, "name") do
			panel.recipient:AddChoice(department.name, id, id == selected)
		end

		for address, label in SortedPairsByValue(state.terminals) do
			if (address != state.address) then
				panel.recipient:AddChoice(label, address, address == selected)
			end
		end
	end

	local function Send(panel)
		local _, recipient = panel.recipient:GetSelected()
		local text = string.Trim(panel.entry:GetValue())

		if (!recipient) then
			LocalPlayer():NotifyLocalized("commsChoose")
			return
		end

		if (text == "") then return end

		PLUGIN:SendTerminalAction("send", recipient, text)
		panel.entry:SetValue("")
	end

	function PROGRAM.Build(panel, state)
		local row = panel:Add("Panel")
		row:Dock(BOTTOM)
		row:DockMargin(0, 8, 0, 0)
		row:SetTall(40)

		PLUGIN:AddTerminalButton(row, L("commsSend"), function()
			Send(panel)
		end):Dock(RIGHT)

		panel.entry = PLUGIN:AddTerminalEntry(row, L("commsHint"))
		panel.entry:Dock(FILL)
		panel.entry:DockMargin(0, 0, 8, 0)
		panel.entry:SetMaximumCharCount(MAX_LENGTH)
		panel.entry.OnEnter = function()
			Send(panel)
		end

		panel.recipient = panel:Add("DComboBox")
		panel.recipient:Dock(BOTTOM)
		panel.recipient:DockMargin(0, 12, 0, 0)
		panel.recipient:SetTall(32)
		panel.recipient:SetFont("ixTerminalText")
		panel.recipient:SetSortItems(false)

		panel.list = panel:Add("DScrollPanel")
		panel.list:Dock(FILL)

		PROGRAM.Update(panel, state)
	end

	function PROGRAM.Update(panel, state)
		UpdateRecipients(panel, state)

		panel.list:Clear()

		if (#state.messages == 0) then
			PLUGIN:AddTerminalText(panel.list, L("commsEmpty"), PLUGIN.colors.hint)
		end

		for _, message in ipairs(state.messages) do
			local text = message.phrase and L(message.phrase, unpack(message.arguments or {})) or message.text

			PLUGIN:AddTerminalText(panel.list, string.format("%s   %s > %s", os.date("%d.%m. %H:%M", message.time),
				GetAuthor(state, message), GetAddressName(state, message.to)), PLUGIN.colors.hint)
			PLUGIN:AddTerminalText(panel.list, text, message.phrase and PLUGIN.colors.accent):DockMargin(0, 0, 0, 12)
		end
	end
end

PLUGIN:RegisterProgram("communications", PROGRAM)
