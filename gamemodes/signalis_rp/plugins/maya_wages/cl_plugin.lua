local PLUGIN = PLUGIN

local function AddLine(parent, text)
	local label = parent:Add("DLabel")
	label:Dock(TOP)
	label:DockMargin(0, 0, 0, 4)
	label:SetText(text)
	label:SizeToContents()

	return label
end

function PLUGIN:OpenCollectWindow(terminal, info)
	if (IsValid(self.window)) then
		self.window:Remove()
	end

	local frame = vgui.Create("DFrame")
	frame:SetTitle(L("wageTerminal"))
	frame:SetSize(360, 250)
	frame:Center()
	frame:MakePopup()
	self.window = frame

	AddLine(frame, L("wageJob", info.job))
	AddLine(frame, L("wageDaily", ix.currency.Get(info.dailyWage)))
	AddLine(frame, L("wagePeriod", info.payRate))
	AddLine(frame, L("wageBase", ix.currency.Get(info.basePay)))

	if (info.bonusPercent > 0) then
		AddLine(frame, L("wageDiligence", info.bonusPercent))
	end

	if (info.oneTimeBonus > 0) then
		AddLine(frame, L("wageOneTime", ix.currency.Get(info.oneTimeBonus)))
	end

	AddLine(frame, L("wageTotal", ix.currency.Get(info.amount))):SetFont("ixMediumFont")

	local bReady = info.nextPayIn <= 0
	AddLine(frame, bReady and L("wageReady") or L("wageNextIn", string.NiceTime(info.nextPayIn)))

	local collectButton = frame:Add("DButton")
	collectButton:Dock(BOTTOM)
	collectButton:SetTall(32)
	collectButton:SetText(bReady and L("wageCollect") or L("wageUnavailable"))
	collectButton:SetEnabled(bReady)

	collectButton.DoClick = function()
		net.Start("ixWageCollect")
			net.WriteEntity(terminal)
		net.SendToServer()

		frame:Close()
	end
end

function PLUGIN:OpenPersonnelWindow(terminal, entries)
	if (IsValid(self.window)) then
		self.window:Remove()
	end

	local frame = vgui.Create("DFrame")
	frame:SetTitle(L("wagePersonnelTerminal"))
	frame:SetSize(480, 440)
	frame:Center()
	frame:MakePopup()
	self.window = frame

	if (#entries == 0) then
		AddLine(frame, L("wageNobodyNearby"))
		return
	end

	local saveButton = frame:Add("DButton")
	saveButton:Dock(BOTTOM)
	saveButton:DockMargin(0, 8, 0, 0)
	saveButton:SetTall(32)
	saveButton:SetText(L("wageSave"))

	local bonusEntry = frame:Add("DTextEntry")
	bonusEntry:Dock(BOTTOM)
	bonusEntry:SetNumeric(true)

	local bonusLabel = frame:Add("DLabel")
	bonusLabel:Dock(BOTTOM)
	bonusLabel:SetText(L("wageFieldBonus"))

	local periodEntry = frame:Add("DTextEntry")
	periodEntry:Dock(BOTTOM)
	periodEntry:SetNumeric(true)

	local periodLabel = frame:Add("DLabel")
	periodLabel:Dock(BOTTOM)
	periodLabel:SetText(L("wageFieldPeriod"))

	local wageEntry = frame:Add("DTextEntry")
	wageEntry:Dock(BOTTOM)
	wageEntry:SetNumeric(true)

	local wageLabel = frame:Add("DLabel")
	wageLabel:Dock(BOTTOM)
	wageLabel:DockMargin(0, 8, 0, 0)

	local list = frame:Add("DListView")
	list:Dock(FILL)
	list:SetMultiSelect(false)
	list:AddColumn(L("wageColName"))
	list:AddColumn(L("wageColJob"))
	list:AddColumn(L("wageColWage"))
	list:AddColumn(L("wageColPeriod"))

	for _, entry in ipairs(entries) do
		list:AddLine(entry.name, entry.job, entry.dailyWage, entry.payRate).entry = entry
	end

	local selected

	list.OnRowSelected = function(_, _, line)
		selected = line.entry

		wageLabel:SetText(L("wageFieldWage", ix.currency.Get(selected.jobWage)))
		wageEntry:SetValue(tostring(selected.wage or ""))
		periodEntry:SetValue(tostring(selected.payRate))
		bonusEntry:SetValue(selected.bonus > 0 and tostring(selected.bonus) or "")
	end

	list:SelectFirstItem()

	saveButton.DoClick = function()
		if (!selected) then
			LocalPlayer():NotifyLocalized("wageSelect")
			return
		end

		local payRate = tonumber(periodEntry:GetValue())

		if (!payRate) then
			LocalPlayer():NotifyLocalized("wageInvalid")
			return
		end

		net.Start("ixWageSetPay")
			net.WriteEntity(terminal)
			net.WriteUInt(selected.charID, 32)
			net.WriteFloat(tonumber(wageEntry:GetValue()) or -1) -- blank is the job's own wage
			net.WriteFloat(payRate)
			net.WriteFloat(tonumber(bonusEntry:GetValue()) or 0)
		net.SendToServer()

		frame:Close()
	end
end

net.Receive("ixWageCollectOpen", function()
	PLUGIN:OpenCollectWindow(net.ReadEntity(), net.ReadTable())
end)

net.Receive("ixWagePersonnelOpen", function()
	PLUGIN:OpenPersonnelWindow(net.ReadEntity(), net.ReadTable())
end)
