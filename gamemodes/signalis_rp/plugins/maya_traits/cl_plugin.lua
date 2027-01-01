local PLUGIN = PLUGIN

local COLOR_POSITIVE = Color(110, 200, 110)
local COLOR_NEGATIVE = Color(215, 90, 80)
local COLOR_DISABLED = Color(110, 110, 110)

-- "+3" for points you get, "-3" for points it costs
local function formatPoints(cost)
	return cost < 0 and "+" .. -cost or "-" .. cost
end

-- who else it's for, nil when anyone can have it
local function getKindText(trait)
	if trait.bioresonant then return L("traitsKindBioresonant") end
	if trait.kind == "gestalt" then return L("traitsKindGestalt") end
	if trait.kind == "replika" then return L("traitsKindReplika") end
end

-- the most expensive first, positive or negative
local function getSortedTraits(traits)
	table.sort(traits, function(a, b)
		local first, second = SH_TRAITS[a], SH_TRAITS[b]

		if first.cost != second.cost then
			return math.abs(first.cost) > math.abs(second.cost)
		end

		return first.name < second.name
	end)

	return traits
end

local PANEL = {}

function PANEL:Init()
	self.points = self:Add("DLabel")
	self.points:SetFont("ixMenuButtonFontSmall")
	self.points:Dock(TOP)

	self.info = self:Add("DLabel")
	self.info:SetFont("ixSmallFont")
	self.info:SetTextColor(color_white)
	self.info:SetWrap(true)
	self.info:SetContentAlignment(7)
	self.info:SetTall(draw.GetFontHeight("ixSmallFont") * 2 + 8)
	self.info:Dock(BOTTOM)
	self.info:DockMargin(0, 8, 0, 0)

	self.lists = self:Add("Panel")
	self.lists:Dock(FILL)

	self.positive = self:AddColumn("traitsPositive", COLOR_POSITIVE)
	self.negative = self:AddColumn("traitsNegative", COLOR_NEGATIVE)

	self.lists.PerformLayout = function(this, width, height)
		local columnWidth = math.floor((width - 8) / 2)

		self.positive.column:SetPos(0, 0)
		self.positive.column:SetSize(columnWidth, height)
		self.negative.column:SetPos(columnWidth + 8, 0)
		self.negative.column:SetSize(columnWidth, height)
	end
end

function PANEL:AddColumn(title, color)
	local column = self.lists:Add("Panel")

	local label = column:Add("DLabel")
	label:SetFont("ixMenuButtonFontSmall")
	label:SetText(L(title))
	label:SetTextColor(color)
	label:SizeToContents()
	label:Dock(TOP)
	label:DockMargin(0, 0, 0, 4)

	local scroll = column:Add("DScrollPanel")
	scroll:Dock(FILL)
	scroll.column = column

	return scroll
end

-- picks go straight into payload.traits, which is sent when the character gets created
-- bEditor shows every trait, points don't matter there
function PANEL:Setup(class, payload, bEditor)
	self.payload = payload
	self.hint = bEditor and "traitsEditHint" or "traitsHint"
	self.points:SetVisible(!bEditor)

	local traits = {}

	for traitID in pairs(SH_TRAITS) do
		if bEditor or PLUGIN:CanTakeTrait(traitID, class) then
			traits[#traits + 1] = traitID
		end
	end

	for _, traitID in ipairs(getSortedTraits(traits)) do
		self:AddTrait(traitID)
	end

	self:Refresh()
end

function PANEL:AddTrait(traitID)
	local trait = SH_TRAITS[traitID]
	local bPositive = trait.cost >= 0
	local color = bPositive and COLOR_POSITIVE or COLOR_NEGATIVE

	local kind = getKindText(trait)

	local button = (bPositive and self.positive or self.negative):Add("DButton")
	button:Dock(TOP)
	button:DockMargin(0, 0, 4, 2)
	button:SetTall(draw.GetFontHeight("ixSmallFont") + 10)
	button:SetText("")

	button.Paint = function(this, width, height)
		local bPicked = self:IsPicked(traitID)
		local bBlocked = !bPicked and self:GetConflict(traitID) != nil

		Schema.ui.DrawFill(0, 0, width, height, ColorAlpha(color, bPicked and 90 or (this:IsHovered() and !bBlocked and 35 or 12)), 6)

		if bPicked then
			surface.SetDrawColor(color)
			surface.DrawRect(0, 0, 3, height)
		end

		local nameWidth = draw.SimpleText(trait.name, "ixSmallFont", 10, height / 2, bBlocked and COLOR_DISABLED or color_white,
			TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		if kind then
			draw.SimpleText(kind, "ixSmallFont", 18 + nameWidth, height / 2, COLOR_DISABLED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		draw.SimpleText(formatPoints(trait.cost), "ixSmallFont", width - 8, height / 2, bBlocked and COLOR_DISABLED or color,
			TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	button.DoClick = function()
		self:Toggle(traitID)
	end

	button.OnCursorEntered = function()
		local conflict = !self:IsPicked(traitID) and self:GetConflict(traitID)

		self.info:SetText(trait.description .. (conflict and " " .. L("traitsConflict", SH_TRAITS[conflict].name, trait.name) or ""))
	end

	button.OnCursorExited = function()
		self.info:SetText(L(self.hint))
	end
end

function PANEL:IsPicked(traitID)
	return table.HasValue(self.payload.traits or {}, traitID)
end

-- the picked trait that blocks this one
function PANEL:GetConflict(traitID)
	for _, other in ipairs(self.payload.traits or {}) do
		if other != traitID and PLUGIN:DoTraitsConflict(traitID, other) then
			return other
		end
	end
end

function PANEL:Toggle(traitID)
	local traits = self.payload.traits
	if !traits then return end

	if !table.RemoveByValue(traits, traitID) then
		if self:GetConflict(traitID) then
			surface.PlaySound("eternalis/signalis_ui/no.wav")
			return
		end

		-- going below 0 points is fine while picking, it only gets checked when they finish
		traits[#traits + 1] = traitID
	end

	LocalPlayer():EmitSound("Helix.Press")
	self:Refresh()
end

function PANEL:Refresh()
	local points = PLUGIN:GetTraitPoints(self.payload.traits)

	self.points:SetText(L("traitsPoints", points))
	self.points:SetTextColor(points < 0 and COLOR_NEGATIVE or color_white)
	self.points:SizeToContents()

	self.info:SetText(L(self.hint))
end

vgui.Register("ixTraitPicker", PANEL, "EditablePanel")

net.Receive("ixTraitEditor", function()
	local name, traits = net.ReadString(), net.ReadTable(true)

	if IsValid(PLUGIN.editor) then
		PLUGIN.editor:Remove()
	end

	local frame = vgui.Create("DFrame")
	frame:SetTitle(L("traitsEditTitle", name))
	frame:SetSize(math.min(ScrW() * 0.8, 900), math.min(ScrH() * 0.8, 700))
	frame:Center()
	frame:MakePopup()
	PLUGIN.editor = frame

	local payload = {traits = traits}

	local save = frame:Add("DButton")
	save:Dock(BOTTOM)
	save:SetTall(32)
	save:SetText("Save")
	save.DoClick = function()
		net.Start("ixTraitEditor")
			net.WriteTable(payload.traits, true)
		net.SendToServer()

		frame:Remove()
	end

	local picker = frame:Add("ixTraitPicker")
	picker:Dock(FILL)
	picker:DockMargin(0, 0, 0, 8)
	picker:Setup(nil, payload, true)
end)

-- your own traits in the "you" tab
function PLUGIN:CreateCharacterInfoCategory(panel)
	local character = LocalPlayer().GetCharacter and LocalPlayer():GetCharacter()
	if !character or !self:AreTraitsEnabled() then return end

	local traits = {}

	for _, traitID in ipairs(character:GetTraits()) do
		if SH_TRAITS[traitID] then
			traits[#traits + 1] = traitID
		end
	end

	if #traits == 0 then return end

	local category = panel:Add("ixCategoryPanel")
	category:SetText(L("traits"))
	category:Dock(TOP)
	category:DockMargin(0, 0, 0, 8)

	for _, traitID in ipairs(getSortedTraits(traits)) do
		local trait = SH_TRAITS[traitID]

		local label = category:Add("DLabel")
		label:SetFont("ixSmallFont")
		label:SetText(trait.name)
		label:SetTextColor(trait.cost >= 0 and COLOR_POSITIVE or COLOR_NEGATIVE)
		label:SetExpensiveShadow(1, color_black)
		label:SizeToContents()
		label:Dock(TOP)
		label:DockMargin(8, 2, 8, 2)
		label:SetHelixTooltip(function(tooltip)
			local name = tooltip:AddRow("name")
			name:SetImportant()
			name:SetText(trait.name)
			name:SizeToContents()

			local description = tooltip:AddRow("description")
			description:SetText(trait.description)
			description:SizeToContents()

			tooltip:SizeToContents()
		end)
	end

	category:SizeToContents()
end
