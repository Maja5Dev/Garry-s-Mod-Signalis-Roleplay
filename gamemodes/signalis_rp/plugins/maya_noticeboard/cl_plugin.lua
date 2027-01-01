local PLUGIN = PLUGIN
local PANEL = {}

local PAPER = Color(226, 220, 200)
local PAPER_HOVERED = Color(244, 239, 224)
local PAPER_LINE = Color(0, 0, 0, 35)
local PAPER_TEXT = Color(32, 30, 28)
local PIN = Color(176, 28, 24)
local CORK = Color(92, 68, 44)

local function SendAction(board, action, id)
	net.Start("ixNoticeboardAction")
		net.WriteEntity(board)
		net.WriteUInt(action, 2)
		net.WriteUInt(id, 32)
	net.SendToServer()
end

function PANEL:Init()
	if (IsValid(PLUGIN.panel)) then
		PLUGIN.panel:Remove()
	end

	PLUGIN.panel = self

	self:SetSize(math.min(ScrW() * 0.9, 760), math.min(ScrH() * 0.9, 560))
	self:Center()
	self:SetTitle(L("noticeboard"))
	self:MakePopup()

	self.hint = self:Add("DLabel")
	self.hint:Dock(TOP)
	self.hint:DockMargin(4, 0, 4, 4)

	self.bottom = self:Add("Panel")
	self.bottom:Dock(BOTTOM)
	self.bottom:DockMargin(0, 6, 0, 0)
	self.bottom:SetTall(28)

	self.pin = self.bottom:Add("DButton")
	self.pin:Dock(RIGHT)
	self.pin:SetWide(120)
	self.pin:SetText(L("noticeboardPin"))
	self.pin.DoClick = function()
		local _, id = self.documents:GetSelected()

		if (id) then
			SendAction(self.board, PLUGIN.ACTION_PIN, id)
		end
	end

	self.documents = self.bottom:Add("DComboBox")
	self.documents:Dock(FILL)
	self.documents:DockMargin(0, 0, 6, 0)

	self.scroll = self:Add("DScrollPanel")
	self.scroll:Dock(FILL)
	self.scroll.Paint = function(_, width, height)
		surface.SetDrawColor(CORK)
		surface.DrawRect(0, 0, width, height)
	end

	self.notices = self.scroll:Add("DIconLayout")
	self.notices:Dock(FILL)
	self.notices:DockMargin(10, 10, 10, 10)
	self.notices:SetSpaceX(10)
	self.notices:SetSpaceY(10)
end

function PANEL:AddNotice(id, name, bCanTake)
	local paper = self.notices:Add("DButton")
	paper:SetSize(134, 160)
	paper:SetText("")
	paper.DoClick = function()
		SendAction(self.board, PLUGIN.ACTION_READ, id)
	end
	paper.Paint = function(this, width, height)
		surface.SetDrawColor(this:IsHovered() and PAPER_HOVERED or PAPER)
		surface.DrawRect(0, 0, width, height)

		surface.SetDrawColor(PAPER_LINE)

		for y = 78, height - 40, 9 do
			surface.DrawRect(12, y, width - 24 - (y % 4) * 9, 2)
		end

		surface.SetDrawColor(PIN)
		surface.DrawRect(width / 2 - 4, 6, 8, 8)
	end

	local title = paper:Add("DLabel")
	title:SetPos(10, 20)
	title:SetSize(114, 52)
	title:SetWrap(true)
	title:SetContentAlignment(8)
	title:SetFont("ixSmallFont")
	title:SetTextColor(PAPER_TEXT)
	title:SetText(name)
	title:SetMouseInputEnabled(false)

	if (bCanTake) then
		local take = paper:Add("DButton")
		take:Dock(BOTTOM)
		take:SetTall(24)
		take:SetFont("ixSmallFont")
		take:SetText(L("noticeboardTake"))
		take.DoClick = function()
			SendAction(self.board, PLUGIN.ACTION_TAKE, id)
		end
	end
end

function PANEL:Setup(board, notices)
	self.board = board
	self.notices:Clear()

	for _, notice in ipairs(notices) do
		self:AddNotice(notice.id, notice.name, notice.bCanTake)
	end

	self.hint:SetText(L(#notices > 0 and "noticeboardHint" or "noticeboardEmpty"))

	self.documents:Clear()

	local writing = ix.plugin.Get("writing")
	local bAny = false

	for _, item in pairs(LocalPlayer():GetCharacter():GetInventory():GetItems()) do
		if (item.base == "base_writing" and writing:GetWrittenPages(item) > 0) then
			self.documents:AddChoice(item:GetName(), item:GetID())
			bAny = true
		end
	end

	self.documents:SetValue(L(bAny and "noticeboardChoose" or "noticeboardNoDocuments"))
	self.documents:SetEnabled(bAny)
	self.pin:SetEnabled(bAny)
end

function PANEL:Think()
	if (self.board and !IsValid(self.board)) then
		self:Remove()
	end
end

vgui.Register("ixNoticeboard", PANEL, "DFrame")

net.Receive("ixNoticeboardOpen", function()
	local board = net.ReadEntity()
	local notices = {}

	for i = 1, net.ReadUInt(8) do
		notices[i] = {
			id = net.ReadUInt(32),
			name = net.ReadString(),
			bCanTake = net.ReadBool()
		}
	end

	if (!IsValid(board)) then return end

	-- it's sent again after every change
	local panel = IsValid(PLUGIN.panel) and PLUGIN.panel.board == board and PLUGIN.panel or vgui.Create("ixNoticeboard")
	panel:Setup(board, notices)
end)
