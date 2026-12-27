
local PLUGIN = PLUGIN
local PANEL = {}

AccessorFunc(PANEL, "itemID", "ItemID", FORCE_NUMBER)

PANEL.page = -1
PANEL.pages = {}

-- Under an examiner everything is lit violet, and only the fluorescent ink stands out.
local inkColor = Color(120, 255, 170)
local inkGlowColor = Color(40, 160, 90, 90)
local examinedTextColor = Color(130, 110, 190)

local function splitLines(lines, maxSize)
	surface.SetFont("SignalisDocumentsFontMedium")

	local newLines = {}

	for k,v in pairs(lines) do
		local words = string.Split(v, " ")
		local line = ""

		for k2, v2 in pairs(words) do
			local lineW, lineH = surface.GetTextSize(line .. v2)
			if lineW > maxSize then
				table.insert(newLines, line)
				line = ""
			end
			line = line .. v2 .. " "
		end

		table.insert(newLines, line)
	end
	return newLines
end

local turnPageSound = "eternalis/signalis_ui/page_turn.wav"
local nextPageTurn = 0
function PANEL:Init()
	if (IsValid(PLUGIN.panel)) then
		PLUGIN.panel:Remove()
	end

	nextPageTurn = CurTime() + 1

	self:SetSize(ScrW(), ScrH())
	self:Center()
	self:SetBackgroundBlur(true)
	self:SetDeleteOnClose(true)
	self:ShowCloseButton(false)
	self:SetDraggable(false)
	self:SetTitle(L("paper"))
	self.Paint = function(this, w, h)
		surface.SetDrawColor(0, 0, 0, 255)
		surface.DrawRect(0, 0, w, h)
	end

	local img_alpha = 0
	local img_bg = vgui.Create("DImage", self)
	self.img_bg = img_bg
	img_bg:SetSize(ScrW(), ScrH())
	img_bg:SetImageColor(Color(255, 255, 255, img_alpha))
	img_bg.Think = function(this)
		if self.inkPages then
			img_bg:SetImageColor(Color(120, 80, 255, img_alpha))
		else
			img_bg:SetImageColor(Color(255, 255, 255, img_alpha))
		end
		if self.page == -1 then
			if img_alpha < 255 then
				img_alpha = img_alpha + 2
			else
				img_alpha = 255
				self.page = 0
			end
		end
		if self.page > 0 then
			if img_alpha > 10 then
				img_alpha = img_alpha - 2
			else
				img_alpha = 10
			end
		end
	end

	-- The last page that has anything on it.
	local function getLastPage()
		return math.max(table.maxn(self.pages), table.maxn(self.inkPages or {}), 1)
	end

	local function formatPage(page)
		if self.startFromPage0 then
			page = page - 1
		end

		if page < 10 then
			return "0" .. tostring(page)
		end

		return tostring(page)
	end

	surface.SetFont("SignalisDocumentsFontBig")
	local fW, fH = surface.GetTextSize("< 000 / 000 >")

	local pW = fW * 1.1
	local pH = fH * 1.1

	self.close = self:Add("DButton")
	self.close:Dock(BOTTOM)
	self.close:SetHeight(pH)
	self.close:DockPadding(0, pH / 12, 0, pH / 12)
	self.close:SetText(L("close"))
	self.close:SetFont("SignalisDocumentsFontMedium")
	self.close.DoClick = function()
		self:Close()
	end

	local pagePanel = self:Add("DPanel")
	pagePanel:SetSize(pW, pH)
	pagePanel:SetPos(ScrW() / 2 - (pW / 2), ScrH() - (ScrH() / 6) - pH + 4)
	pagePanel.Paint = function(this, w, h)
		if self.page > 0 then
			draw.TextShadow({
				text = "/ " .. formatPage(getLastPage()),
				font = "SignalisDocumentsFontBig",
				pos = {w / 2, h / 2},
				xalign = TEXT_ALIGN_LEFT,
				yalign = TEXT_ALIGN_CENTER,
				color = color_white
			}, 1, 255)
		end
	end
	pagePanel.Think = function(this)
		self.pageEntry:SetVisible(self.page > 0)
	end
	pagePanel.PerformLayout = function(this, w, h)
		-- Wide enough for the longest page number, ending just before the "/".
		surface.SetFont("SignalisDocumentsFontBig")
		local entryW = surface.GetTextSize(string.rep("0", #formatPage(getLastPage()))) + 12

		self.pageEntry:SetSize(entryW, h)
		self.pageEntry:SetPos(w / 2 - entryW - 4, 0)
	end

	-- The current page number, type another one and press enter to jump to it.
	self.pageEntry = pagePanel:Add("DTextEntry")
	self.pageEntry:SetFont("SignalisDocumentsFontBig")
	self.pageEntry:SetNumeric(true)
	self.pageEntry:SetPaintBackground(false)
	self.pageEntry:SetTextColor(color_white)
	self.pageEntry:SetCursorColor(color_white)
	self.pageEntry:SetVisible(false)

	local buttonPageLeft = pagePanel:Add("DButton")
	buttonPageLeft:SetText("")
	buttonPageLeft:SetSize(pH, pH)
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

	local buttonPageRight = pagePanel:Add("DButton")
	buttonPageRight:SetText("")
	buttonPageRight:SetSize(pH, pH)
	buttonPageRight:Dock(RIGHT)
	buttonPageRight.Paint = function(this, w, h)
		if self.page > -1 and self.page < getLastPage() then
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

	local tW = ScrW() * 0.65
	local tH = ScrH() * 0.5

	if ScrW() < 1600 then
		tW = ScrW() * 0.8
		tH = ScrH() * 0.6
	end

	self.scrollpanel = self:Add("DScrollPanel")
	self.scrollpanel:SetPos(ScrW() / 2 - (tW / 2), ScrH() / 2 - (tH / 2))
	self.scrollpanel:SetSize(tW, tH)

	local textPanels = {}
	local function populatePages()
		for k,v in pairs(textPanels) do
			v:Remove()
		end

		textPanels = {}

		local textHeight = ScreenScaleH(15) * 1.1
		local textColor = self.inkPages and examinedTextColor or color_white

		if self.pages[self.page] then
			if isstring(self.pages[self.page]) then
				local preparedLines = string.Split(self.pages[self.page], "\n")
				preparedLines = splitLines(preparedLines, tW)

				for k,v in ipairs(preparedLines) do
					local textPanel = self.scrollpanel:Add("DPanel")
					textPanel:SetSize(tW, textHeight)
					textPanel:Dock(TOP)
					textPanel.Paint = function(this, w, h)
						draw.TextShadow({
							text = v,
							font = "SignalisDocumentsFontMedium",
							pos = {8, h / 2},
							xalign = TEXT_ALIGN_LEFT,
							yalign = TEXT_ALIGN_CENTER,
							color = textColor
						}, 1, 255)
					end
					table.insert(textPanels, textPanel)
					self.scrollpanel:AddItem(textPanel)
				end
			end

			if istable(self.pages[self.page]) then
				local posY = 8
				for k, v in pairs(self.pages[self.page]) do
					local txt = ""
					local clr = color_white
					local xalign = TEXT_ALIGN_LEFT

					if isstring(v) then
						txt = v
					end

					if istable(v) then
						txt = v[1]
						if v[2] then
							clr = v[2]
						end
						if v[3] then
							xalign = v[3]
						end
					end

					local preparedLines = string.Split(txt, "\n")
					preparedLines = splitLines(preparedLines, tW)

					for i, v2 in ipairs(preparedLines) do
						local textPanel = self.scrollpanel:Add("DPanel")
						textPanel:SetSize(tW, textHeight)
						textPanel:Dock(TOP)
						textPanel.Paint = function(this, w, h)
							local posX = 8
							if xalign == TEXT_ALIGN_CENTER then
								posX = w / 2
							end
							draw.TextShadow({
								text = v2,
								font = "SignalisDocumentsFontMedium",
								pos = {posX, h / 2},
								xalign = xalign,
								yalign = TEXT_ALIGN_CENTER,
								color = textColor
							}, 1, 255)
						end
						table.insert(textPanels, textPanel)
						self.scrollpanel:AddItem(textPanel)
					end
				end
			end
		end

		-- Below the normal text, so both can be read.
		local ink = self.inkPages and self.inkPages[self.page]

		if ink then
			for _, line in ipairs(splitLines(string.Split(ink, "\n"), tW)) do
				local textPanel = self.scrollpanel:Add("DPanel")
				textPanel:SetSize(tW, textHeight)
				textPanel:Dock(TOP)
				textPanel.Paint = function(this, w, h)
					draw.SimpleTextOutlined(line, "SignalisDocumentsFontMedium", 8, h / 2, inkColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 2, inkGlowColor)
				end
				table.insert(textPanels, textPanel)
				self.scrollpanel:AddItem(textPanel)
			end
		end
	end

	local function goToPage(page)
		page = math.Clamp(math.floor(page), 1, getLastPage())

		if page != self.page then
			self.page = page
			surface.PlaySound(turnPageSound)
			nextPageTurn = CurTime() + 0.3
			populatePages()
		end

		self.pageEntry:SetText(formatPage(self.page))
		pagePanel:InvalidateLayout()
	end

	buttonPageLeft.DoClick = function()
		if nextPageTurn < CurTime() and self.page > 1 then
			goToPage(self.page - 1)
		end
	end

	buttonPageRight.DoClick = function()
		if nextPageTurn < CurTime() and self.page > -1 and self.page < getLastPage() then
			goToPage(self.page + 1)
		end
	end

	self.pageEntry.OnEnter = function(this)
		local page = tonumber(this:GetValue())

		if page and self.startFromPage0 then
			page = page + 1
		end

		goToPage(page or self.page)
	end

	populatePages()

	self:MakePopup()
	PLUGIN.panel = self
end

function PANEL:OnRemove()
	PLUGIN.panel = nil
end

vgui.Register("ixPaperView", PANEL, "DFrame")
