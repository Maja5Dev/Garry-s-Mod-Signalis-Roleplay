
local PLUGIN = PLUGIN
local PANEL = {}

function PANEL:Init()
	if (IsValid(PLUGIN.panel)) then
		PLUGIN.panel:Remove()
	end

	self:SetSize(420, 130)
	self:Center()
	self:SetBackgroundBlur(true)
	self:SetDeleteOnClose(true)
	self:SetTitle("Fluorescence examiner")

	local label = self:Add("DLabel")
	label:Dock(TOP)
	label:SetText("Document to examine")

	self.document = self:Add("DComboBox")
	self.document:Dock(TOP)

	local count = 0

	for _, item in pairs(LocalPlayer():GetCharacter():GetInventory():GetItems()) do
		if (item.base == "base_writing") then
			self.document:AddChoice(item:GetName(), item:GetID())
			count = count + 1
		end
	end

	self.document:SetValue(count > 0 and "Choose a document" or L("examinerNoDocument"))

	local examineButton = self:Add("DButton")
	examineButton:Dock(BOTTOM)
	examineButton:SetTall(28)
	examineButton:SetText("Examine")
	examineButton.DoClick = function()
		local _, itemID = self.document:GetSelected()

		if (!itemID) then
			ix.util.NotifyLocalized("examinerChoose")
			return
		end

		netstream.Start("ixWritingExamine", self.examiner, itemID)
		self:Close()
	end

	self:MakePopup()
	PLUGIN.panel = self
end

function PANEL:SetExaminer(examiner)
	self.examiner = examiner
end

function PANEL:OnRemove()
	PLUGIN.panel = nil
end

vgui.Register("ixWritingExaminer", PANEL, "DFrame")
