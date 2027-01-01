local PLUGIN = PLUGIN

-- What a diskette without a program of its own opens: a file that anyone who has the diskette can read and rewrite.
local PROGRAM = {name = "terminalProgramData", icon = "data"}

local MAX_TITLE = 40
local MAX_TEXT = 2000

if (SERVER) then
	ix.log.AddType("terminalWrite", function(client, title, text)
		return string.format("%s wrote a diskette titled \"%s\": %s", client:Name(), title, text)
	end)

	function PROGRAM.GetState(terminal)
		local data = terminal.diskette.data

		return {title = data.title or "", text = data.text or ""}
	end

	PROGRAM.actions = {
		save = function(terminal, client, title, text)
			title = string.Trim((title:gsub("%c", " "))):utf8sub(1, MAX_TITLE)
			text = text:utf8sub(1, MAX_TEXT)

			terminal.diskette.data.title = title != "" and title or nil
			terminal.diskette.data.text = text != "" and text or nil

			client:NotifyLocalized("dataSaved")
			ix.log.Add(client, "terminalWrite", title, text)
			PLUGIN:SaveData()
		end
	}
else
	local function SetFile(panel, state)
		panel.title:SetValue(state.title)
		panel.text:SetValue(state.text)
		panel.loaded = state
	end

	function PROGRAM.Build(panel, state)
		panel.title = PLUGIN:AddTerminalEntry(panel, L("dataTitle"))
		panel.title:Dock(TOP)
		panel.title:DockMargin(0, 0, 0, 8)
		panel.title:SetTall(36)
		panel.title:SetMaximumCharCount(MAX_TITLE)

		local row = panel:Add("Panel")
		row:Dock(BOTTOM)
		row:DockMargin(0, 8, 0, 0)
		row:SetTall(40)

		PLUGIN:AddTerminalButton(row, L("dataSave"), function()
			PLUGIN:SendTerminalAction("save", panel.title:GetValue(), panel.text:GetValue())
		end):Dock(LEFT)

		local count = row:Add("DLabel")
		count:Dock(RIGHT)
		count:SetWide(200)
		count:SetContentAlignment(6)
		count:SetFont("ixTerminalText")
		count:SetTextColor(PLUGIN.colors.hint)
		count.Think = function(label)
			label:SetText(panel.text:GetValue():utf8len() .. "/" .. MAX_TEXT)
		end

		panel.text = PLUGIN:AddTerminalEntry(panel, L("dataEmpty"))
		panel.text:Dock(FILL)
		panel.text:SetMultiline(true)
		panel.text:SetMaximumCharCount(MAX_TEXT)

		SetFile(panel, state)
	end

	-- Someone else may have saved the file, which only replaces it here if nothing has been typed yet
	function PROGRAM.Update(panel, state)
		local title, text = panel.title:GetValue(), panel.text:GetValue()

		if (title == panel.loaded.title and text == panel.loaded.text) then
			SetFile(panel, state)
		elseif (title == state.title and text == state.text) then
			panel.loaded = state
		end
	end
end

PLUGIN:RegisterProgram("data", PROGRAM)
