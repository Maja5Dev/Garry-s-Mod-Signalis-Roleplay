
local PLUGIN = PLUGIN
local PANEL = {}

function PANEL:Init()
	if (IsValid(PLUGIN.panel)) then
		PLUGIN.panel:Remove()
	end

	self:SetSize(420, 260)
	self:Center()
	self:SetBackgroundBlur(true)
	self:SetDeleteOnClose(true)
	self:SetTitle("Photocopier")

	local client = LocalPlayer()
	local sources, targets = {}, {}

	for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
		if (item.base != "base_writing") then
			continue
		end

		local written = PLUGIN:GetWrittenPages(item)
		local option = {
			item = item,
			written = written,
			label = string.format("%s (%d/%d pages)", item:GetName(), written, item.maxPages)
		}

		if (written > 0) then
			sources[#sources + 1] = option
		end

		if (PLUGIN:CanEditDocument(client, item)) then
			targets[#targets + 1] = option
		end
	end

	local sourceLabel = self:Add("DLabel")
	sourceLabel:Dock(TOP)
	sourceLabel:SetText("Copy from")

	self.source = self:Add("DComboBox")
	self.source:Dock(TOP)
	self.source:SetValue(#sources > 0 and "Choose a document" or L("photocopierNoSource"))

	for _, v in ipairs(sources) do
		self.source:AddChoice(v.label, v)
	end

	local targetLabel = self:Add("DLabel")
	targetLabel:Dock(TOP)
	targetLabel:DockMargin(0, 8, 0, 0)
	targetLabel:SetText("Copy onto")

	self.target = self:Add("DComboBox")
	self.target:Dock(TOP)
	self.target:SetValue(#targets > 0 and "Choose a document" or L("photocopierNoTarget"))

	for _, v in ipairs(targets) do
		self.target:AddChoice(v.label, v)
	end

	local rangeLabel = self:Add("DLabel")
	rangeLabel:Dock(TOP)
	rangeLabel:DockMargin(0, 8, 0, 0)
	rangeLabel:SetText("Pages to copy, counting only written ones (for example 3-10, leave empty for all)")
	rangeLabel:SetWrap(true)
	rangeLabel:SetAutoStretchVertical(true)

	self.range = self:Add("DTextEntry")
	self.range:Dock(TOP)

	local copyButton = self:Add("DButton")
	copyButton:Dock(BOTTOM)
	copyButton:SetTall(28)
	copyButton:SetText("Copy")
	copyButton.DoClick = function()
		self:Copy()
	end

	self:MakePopup()
	PLUGIN.panel = self
end

function PANEL:SetCopier(copier)
	self.copier = copier
end

function PANEL:Copy()
	local _, source = self.source:GetSelected()
	local _, target = self.target:GetSelected()

	if (!source or !target) then
		ix.util.NotifyLocalized("photocopierChoose")
		return
	end

	if (source.item == target.item) then
		ix.util.NotifyLocalized("photocopierSameDocument")
		return
	end

	-- 0 copies every written page, the server checks the range again.
	local firstPage, lastPage = 0, 0
	local range = self.range:GetValue():Trim()

	if (range != "") then
		firstPage, lastPage = range:match("^(%d+)%s*%-%s*(%d+)$")

		if (!firstPage) then
			firstPage = range:match("^(%d+)$") -- a single page
			lastPage = firstPage
		end

		firstPage, lastPage = tonumber(firstPage), tonumber(lastPage)

		if (!firstPage or firstPage < 1 or firstPage > lastPage or lastPage > source.written) then
			ix.util.NotifyLocalized("photocopierBadRange")
			return
		end
	elseif (source.written > target.item.maxPages) then
		ix.util.NotifyLocalized("photocopierNoRoom", target.item:GetName(), target.item.maxPages)
		return
	end

	local function send()
		if (IsValid(self)) then
			netstream.Start("ixWritingPhotocopy", self.copier, source.item:GetID(), target.item:GetID(), firstPage, lastPage)
			self:Close()
		end
	end

	if (target.written > 0) then
		Derma_Query(L("photocopierOverwrite"), "Photocopier", L("yes"), send, L("no"))
	else
		send()
	end
end

function PANEL:OnRemove()
	PLUGIN.panel = nil
end

vgui.Register("ixPhotocopier", PANEL, "DFrame")
