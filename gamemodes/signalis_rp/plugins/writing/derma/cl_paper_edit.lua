
local PLUGIN = PLUGIN
local PANEL = {}

AccessorFunc(PANEL, "bEditable", "Editable", FORCE_BOOL)
AccessorFunc(PANEL, "bInk", "Ink", FORCE_BOOL)
AccessorFunc(PANEL, "itemID", "ItemID", FORCE_NUMBER)

local turnPageSound = "eternalis/signalis_ui/page_turn.wav"

PANEL.page = 1
PANEL.pages = {}
PANEL.maxPages = 1

local inkColor = Color(120, 255, 170)

function PANEL:Init()
	if (IsValid(PLUGIN.panel)) then
		PLUGIN.panel:Remove()
	end

	self:SetSize(math.min(1100, ScrW() * 0.9), math.min(700, ScrH() * 0.85))
	self:Center()
	self:SetBackgroundBlur(true)
	self:SetDeleteOnClose(true)
	self:SetTitle("Edit paper text")

	self.close = self:Add("DButton")
	self.close:Dock(BOTTOM)
	self.close:DockMargin(0, 4, 0, 0)
	self.close:SetTall(40)
	self.close:SetText(L("close"))
	self.close:SetFont("SignalisDocumentsFontMedium")
	self.close.DoClick = function()
		if (self.bEditable) then
			self:SavePage()

			if (!PLUGIN:IsDocumentSmallEnough(self.pages, self.bInk and PLUGIN.maxInkSize or nil)) then
				ix.util.NotifyLocalized(self.bInk and "writingInkTooLong" or "writingTooLong")
				return
			end

			netstream.Start(self.bInk and "ixWritingInk" or "ixWritingEdit", self.itemID, self.pages)
		end

		self:Close()
	end

	local panel = self:Add("DPanel")
	panel:Dock(FILL)

	local bW = 48

	local pagePanel = panel:Add("DPanel")
	pagePanel:SetHeight(bW)
	pagePanel:Dock(BOTTOM)
	pagePanel.Paint = function(this, w, h)
		local x = self.pageEntry:GetX()

		draw.TextShadow({
			text = "Page:",
			font = "SignalisDocumentsFontMedium",
			pos = {x - 8, h / 2},
			xalign = TEXT_ALIGN_RIGHT,
			yalign = TEXT_ALIGN_CENTER,
			color = color_white
		}, 1, 255)

		draw.TextShadow({
			text = "/ " .. self.maxPages,
			font = "SignalisDocumentsFontMedium",
			pos = {x + self.pageEntry:GetWide() + 8, h / 2},
			xalign = TEXT_ALIGN_LEFT,
			yalign = TEXT_ALIGN_CENTER,
			color = color_white
		}, 1, 255)
	end
	pagePanel.PerformLayout = function(this, w, h)
		self.pageEntry:SetSize(64, h - 16)
		self.pageEntry:SetPos(w / 2 - 32, 8)
	end

	-- Type a page number and press enter to jump to it.
	self.pageEntry = pagePanel:Add("DTextEntry")
	self.pageEntry:SetNumeric(true)
	self.pageEntry:SetFont("SignalisDocumentsFontSmall")
	self.pageEntry:SetText("1")
	self.pageEntry.OnEnter = function(this)
		self:SetPage(tonumber(this:GetValue()) or self.page)
	end
	self.pageEntry.OnLoseFocus = function(this)
		this:SetText(tostring(self.page))
	end

	local buttonPageLeft = pagePanel:Add("DButton")
	buttonPageLeft:SetText("")
	buttonPageLeft:SetSize(bW, bW)
	buttonPageLeft:Dock(LEFT)
	buttonPageLeft.Paint = function(this, w, h)
		if self.page > 1 then
			draw.TextShadow({
				text = "<",
				font = "SignalisDocumentsFontBig",
				pos = {w / 2, h / 2},
				xalign = TEXT_ALIGN_CENTER,
				yalign = TEXT_ALIGN_CENTER,
				color = color_white
			}, 1, 255)
		end
	end
	buttonPageLeft.DoClick = function()
		if self.page > 1 then
			self:SetPage(self.page - 1)
		end
	end

	local buttonPageRight = pagePanel:Add("DButton")
	buttonPageRight:SetText("")
	buttonPageRight:SetSize(bW, bW)
	buttonPageRight:Dock(RIGHT)
	buttonPageRight.Paint = function(this, w, h)
		if self.page < self.maxPages then
			draw.TextShadow({
				text = ">",
				font = "SignalisDocumentsFontBig",
				pos = {w / 2, h / 2},
				xalign = TEXT_ALIGN_CENTER,
				yalign = TEXT_ALIGN_CENTER,
				color = color_white
			}, 1, 255)
		end
	end
	buttonPageRight.DoClick = function()
		if self.page < self.maxPages and (self.bInk or string.len(self.text:GetValue()) > 0) then
			self:SetPage(self.page + 1)
		end
	end

	self.text = panel:Add("DTextEntry")
	self.text:SetMultiline(true)
	self.text:SetEditable(false)
	self.text:SetDisabled(true)
	self.text:SetFont("SignalisDocumentsFontSmall")
	self.text:SetPaintBackground(false)
	self.text:Dock(FILL)
	self.text:SetTextColor(color_white)

	self.text.OnTextChanged = function()
		local text = self.text:GetValue()

		if (text:len() > PLUGIN.maxLength) then
			local newText = text:sub(1, PLUGIN.maxLength)

			self.text:SetValue(newText)
			self.text:SetText(newText)
			self.text:SetCaretPos(newText:len())

			surface.PlaySound("common/talk.wav")
		end
	end

	self:MakePopup()

	self.bEditable = false
	PLUGIN.panel = self
end

function PANEL:SetEditable(bValue)
	bValue = tobool(bValue)

	if (bValue == self.bEditable) then
		return
	end

	if (bValue) then
		self.close:SetText(L("save"))
		self.text:SetEditable(true)
		self.text:SetDisabled(false)
	else
		self.close:SetText(L("close"))
		self.text:SetEditable(false)
		self.text:SetDisabled(true)
	end

	self.bEditable = bValue
end

-- Writes in fluorescent ink. The pages start out empty, and what's typed is added to the document instead of replacing it.
function PANEL:SetInk(bValue)
	self.bInk = tobool(bValue)

	if (self.bInk) then
		self:SetTitle("Write in fluorescent ink (it can't be seen or erased once it dries)")
		self.text:SetTextColor(inkColor)
		self.text:SetCursorColor(inkColor)
	end
end

-- Pre-written pages aren't plain text, so they're left alone unless something was typed over them.
function PANEL:SavePage()
	local text = self.text:GetValue()

	if (isstring(self.pages[self.page]) or text != "") then
		self.pages[self.page] = text
	end
end

function PANEL:ShowPage()
	local page = self.pages[self.page]

	self.text:SetValue(isstring(page) and page or "")
	self.pageEntry:SetText(tostring(self.page))
end

function PANEL:SetPage(page)
	page = math.Clamp(math.floor(page), 1, self.maxPages)

	if (page != self.page) then
		self:SavePage()
		self.page = page
		surface.PlaySound(turnPageSound)
	end

	self:ShowPage()
end

function PANEL:SetText(text)
	self.text:SetValue(text)
	self.pages[self.page] = text
end

function PANEL:SetPages(pages)
	self.pages = pages
	self:ShowPage()
end

function PANEL:OnRemove()
	PLUGIN.panel = nil
end

vgui.Register("ixPaperEdit", PANEL, "DFrame")
