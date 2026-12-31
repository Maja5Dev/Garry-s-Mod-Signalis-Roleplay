local PLUGIN = PLUGIN

local whiteColor = Color(225, 228, 220)
local greyColor = Color(105, 98, 98)

-- the inspector's window and the Replika's, someone can have both
local frame, questionFrame

local function createFrame(w, h, title)
	local panel = vgui.Create("DFrame")
	panel:SetSize(math.min(w, ScrW() - 40), math.min(h, ScrH() - 40))
	panel:Center()
	panel:SetTitle(title)
	panel:ShowCloseButton(false)
	panel:DockPadding(16, 40, 16, 16)
	panel:MakePopup()

	return panel
end

local function createButton(parent, text)
	local button = parent:Add("DButton")
	button:Dock(TOP)
	button:DockMargin(0, 0, 0, 6)
	button:SetTall(34)
	button:SetFont("HealthStatusView3")
	button:SetText(text)

	return button
end

local function createLabel(parent, text, color)
	local label = parent:Add("DLabel")
	label:Dock(TOP)
	label:DockMargin(0, 0, 0, 6)
	label:SetFont("HealthStatusView3")
	label:SetTextColor(color)
	label:SetText(text)
	label:SetWrap(true)
	label:SetAutoStretchVertical(true)

	return label
end

local function isFinished(buttons)
	for _, button in pairs(buttons) do
		if !button.bAnswered then
			return false
		end
	end

	return true
end

function PLUGIN:GetPlayerEntityMenu(target, options)
	if self:CanInspect(LocalPlayer(), target) then
		options["Inspect Persona"] = true
	end
end

-- what the Protektor sees
net.Receive("ixInspectionOpen", function()
	local target = net.ReadEntity()
	local questions = net.ReadTable()

	if IsValid(frame) then
		frame:Remove()
	end

	frame = createFrame(760, 680, L("inspectionTitle", IsValid(target) and target:Name() or "?"))
	frame.buttons = {}

	local close = createButton(frame, L("inspectionCancel"))
	close:Dock(BOTTOM)
	close:DockMargin(0, 6, 0, 0)
	close.DoClick = function()
		frame:Remove()
	end

	local verdicts = frame:Add("DPanel")
	verdicts:Dock(BOTTOM)
	verdicts:SetTall(34)
	verdicts:SetPaintBackground(false)

	local note = frame:Add("DTextEntry")
	note:Dock(BOTTOM)
	note:DockMargin(0, 6, 0, 6)
	note:SetTall(30)
	note:SetFont("HealthStatusView3")
	note:SetPlaceholderText(L("inspectionNote"))

	frame.verdicts = {}

	for i in ipairs(PLUGIN.verdicts) do
		local button = createButton(verdicts, L("personaVerdict" .. i))
		button:Dock(LEFT)
		button:DockMargin(0, 0, 6, 0)
		button:SetEnabled(false) -- until something was answered
		button.DoClick = function()
			net.Start("ixInspectionReport")
				net.WriteUInt(i, 4)
				net.WriteString(note:GetValue():utf8sub(1, PLUGIN.inspectionNoteLength))
			net.SendToServer()

			frame:Remove()
		end

		frame.verdicts[i] = button
	end

	verdicts.PerformLayout = function(_, w)
		for _, button in ipairs(frame.verdicts) do
			button:SetWide(w / #PLUGIN.verdicts - 6)
		end
	end

	local scroll = frame:Add("DScrollPanel")
	scroll:Dock(FILL)

	createLabel(scroll, L("inspectionHelp"), greyColor)

	for _, id in ipairs(questions) do
		local button = createButton(scroll, PLUGIN.questions[id][1])
		button.answer = createLabel(scroll, "", whiteColor)
		button.answer:SetVisible(false)

		button.DoClick = function()
			net.Start("ixInspectionAsk")
				net.WriteUInt(id, 8)
			net.SendToServer()

			surface.PlaySound("eternalis/signalis_ui/confirm.wav")
		end

		frame.buttons[id] = button
	end
end)

net.Receive("ixInspectionResult", function()
	local id = net.ReadUInt(8)
	local answer = net.ReadString()
	local time = net.ReadFloat()

	if !IsValid(frame) or !frame.buttons[id] then return end

	local button = frame.buttons[id]
	button.bAnswered = true
	button:SetEnabled(false)
	button.answer:SetText(L("inspectionAnswer", answer, math.Round(time, 1)))
	button.answer:SetVisible(true)
	button.answer:GetParent():InvalidateLayout()

	for _, verdict in ipairs(frame.verdicts) do
		verdict:SetEnabled(true)
	end

	surface.PlaySound(isFinished(frame.buttons) and "eternalis/signalis_ui/save.wav" or "eternalis/signalis_ui/select.wav")
end)

-- what the Replika sees, the letters are already lost when it arrives
net.Receive("ixInspectionQuestion", function()
	local inspector = net.ReadEntity()
	local id = net.ReadUInt(8)
	local options = net.ReadTable()

	if IsValid(questionFrame) then
		questionFrame:Remove()
	end

	local finish = CurTime() + PLUGIN.inspectionTime

	questionFrame = createFrame(620, 320, L("inspectionQuestionTitle", IsValid(inspector) and inspector:Name() or "?"))
	createLabel(questionFrame, PLUGIN.questions[id][1], whiteColor)

	local function answer(index)
		net.Start("ixInspectionAnswer")
			net.WriteEntity(inspector)
			net.WriteUInt(index, 4)
		net.SendToServer()

		questionFrame:Remove()
	end

	for i, text in ipairs(options) do
		createButton(questionFrame, text).DoClick = function()
			answer(i)
		end
	end

	createButton(questionFrame, L("inspectionRefuse")).DoClick = function()
		answer(0)
	end

	local bar = questionFrame:Add("DPanel")
	bar:Dock(BOTTOM)
	bar:SetTall(8)
	bar.Paint = function(_, w, h)
		surface.SetDrawColor(ix.config.Get("color"))
		surface.DrawRect(0, 0, w * math.Clamp((finish - CurTime()) / PLUGIN.inspectionTime, 0, 1), h)
	end

	questionFrame.Think = function(self)
		-- the server writes down that there was no answer
		if finish < CurTime() or !LocalPlayer():Alive() then
			self:Remove()
		end
	end

	surface.PlaySound("eternalis/signalis_ui/radio_switch.wav")
end)
