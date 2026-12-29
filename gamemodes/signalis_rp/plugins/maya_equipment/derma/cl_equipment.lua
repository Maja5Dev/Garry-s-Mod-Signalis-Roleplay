-- The equipment next to the inventory. The whole menu is one drawing with the boxes, their names and the lines to the body in
-- it, the panels only put the items into the boxes.

-- this folder loads before sh_plugin.lua, so the table might not exist yet
ix.equipment = ix.equipment or {}

local RECEIVER_NAME = "ixInventoryItem"
local MATERIAL_PATH = "ui/equipment/"
local MOVE_SOUND = "eternalis/items/interact/item_put.wav"

-- in pixels of the drawing
local ART_W, ART_H = 300, 466
-- the orange part of a box with its name
local BOX_HEADER = 9
-- where the character model goes: x, y, width, height
local MODEL_AREA = {66, 18, 168, 288}
local TOGGLE_X, TOGGLE_Y = 245, 3
-- the image is more broken below each of these parts of the health: menu_replika_1.png, menu_replika_2.png and so on
local DAMAGE_STAGES = {0.8, 0.6, 0.4, 0.2}
-- the middle of the face, the eyes start to glow at the first damage stage
local EYES_X, EYES_Y = 150, 68
-- how much of the glow changes in a second
local EYES_SPEED = 0.15

local materials = {}

-- Without "smooth" the pixels stay sharp, but at sizes like 1.5 the thin lines would be uneven
local function GetMaterial(name, scale)
	local bSmooth = scale != nil and scale % 1 != 0
	local key = bSmooth and name .. "_smooth" or name

	materials[key] = materials[key] or Material(MATERIAL_PATH .. name .. ".png", bSmooth and "smooth" or nil)

	return materials[key]
end

-- How big the drawing can be. The pixels stay sharp and the same size, unless it would only fit at its smallest size
function ix.equipment.GetArtScale(w, h)
	local scale = math.min(w / ART_W, h / ART_H)

	return scale >= 2 and math.floor(scale) or scale
end

function ix.equipment.GetArtSize(w, h)
	local scale = ix.equipment.GetArtScale(w, h)

	return math.floor(ART_W * scale), math.floor(ART_H * scale)
end

local function DrawArt(name, x, y, scale, alpha)
	local material = GetMaterial(name, scale)
	if (material:IsError()) then return end

	surface.SetMaterial(material)
	surface.SetDrawColor(255, 255, 255, alpha or 255)
	surface.DrawTexturedRect(math.floor(x), math.floor(y), math.floor(material:Width() * scale), math.floor(material:Height() * scale))
end

-- the same, but x and y are the middle
local function DrawArtCentered(name, x, y, scale, alpha)
	local material = GetMaterial(name)

	DrawArt(name, x - material:Width() * scale * 0.5, y - material:Height() * scale * 0.5, scale, alpha)
end

-- from 0 to 1
local function GetHealth(client)
	if (!client:Alive()) then return 0 end

	return math.Clamp(client:Health() / math.max(client:GetMaxHealth(), 1), 0, 1)
end

-- 0 is undamaged
local function GetDamageStage(health)
	local stage = 0

	for i, limit in ipairs(DAMAGE_STAGES) do
		if (health < limit) then
			stage = i
		end
	end

	return stage
end

local function GetDraggedItem()
	if (!dragndrop.IsDragging()) then return end

	local icon = (dragndrop.GetDroppable(RECEIVER_NAME) or {})[1]

	return IsValid(icon) and icon.itemTable or nil
end

local function CanCombine(target, item)
	local info = target.functions.combine

	return info and target.id != item.id and (!info.OnCanRun or info.OnCanRun(target, {item.id}) != false)
end

-- one slot

local PANEL = {}

function PANEL:Init()
	self.panels = {}
	self:Receiver(RECEIVER_NAME, self.ReceiveDrop)

	-- AddIcon of the normal inventory makes the icons, it only sees one big cell
	local column = setmetatable({}, {__index = function() return self end})
	self.slots = setmetatable({}, {__index = function() return column end})

	self:SetHelixTooltip(function(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L(self.slot.phrase))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L(self.slot.description or self.slot.phrase .. "Desc"))
		description:SizeToContents()

		if (self:IsLocked()) then
			local locked = tooltip:AddRow("locked")
			locked:SetText(L("equipmentReplikaOnly"))
			locked:SetBackgroundColor(derma.GetColor("Error", tooltip))
			locked:SizeToContents()
		end
	end)
end

function PANEL:GetInventory()
	return ix.item.inventories[self:GetParent().inventoryID]
end

function PANEL:GetItem()
	local inventory = self:GetInventory()

	return inventory and inventory.slots and ix.equipment.GetItem(inventory, self.slot)
end

function PANEL:IsLocked()
	local inventory = self:GetInventory()
	local owner = self:GetParent().bOwn and LocalPlayer() or inventory and inventory:GetOwner()

	return !ix.equipment.CanUseSlot(self.slot, owner)
end

function PANEL:GetHeaderHeight()
	return math.floor(BOX_HEADER * self:GetParent().scale)
end

function PANEL:SetSlot(slot)
	self.slot = slot
end

function PANEL:Think()
	local item = self:GetItem()
	local itemID = item and item.id
	local bMissing = item and !IsValid(self.icon)

	if (itemID != self.itemID or bMissing) then
		-- not while the menu is opening, that opens the bags already
		local bChanged = self.bChecked and itemID != self.itemID

		self.itemID = itemID
		self:BuildIcon(item)

		if (bChanged and item) then
			self:ReopenBag(item)
		end
	end

	self.bChecked = true
end

function PANEL:PerformLayout(w, h)
	if (self.lastW != w or self.lastH != h) then
		self.lastW, self.lastH = w, h

		if (IsValid(self.icon)) then
			self:BuildIcon(self:GetItem())
		end
	end
end

-- Helix closes the window of a bag when it's moved somewhere else
function PANEL:ReopenBag(item)
	if (!self:GetParent().bOwn or !item.isBag or !item.GetInventory or !ix.option.Get("openBags", true)) then return end

	timer.Simple(0.1, function()
		if (!IsValid(self) or self.itemID != item.id or !IsValid(ix.gui.menuInventoryContainer)) then return end

		local inventory = item:GetInventory()

		if (inventory and !IsValid(ix.gui["inv" .. inventory:GetID()])) then
			item.functions.View.OnClick(item)
			ix.gui.menuInventoryContainer:InvalidateLayout()
		end
	end)
end

function PANEL:BuildIcon(item)
	if (IsValid(self.icon)) then
		self.icon:Remove()
	end

	self.icon = nil

	if (!item) then return end

	local header = self:GetHeaderHeight()
	-- some space for the tab on the left
	local left = item.functions.Equip and 14 or 0
	local availableW, availableH = self:GetWide() - 8 - left, self:GetTall() - header - 6
	if (availableW <= 0 or availableH <= 0) then return end

	self.invID = self:GetParent().inventoryID
	self.iconSize = math.floor(math.min(availableW / item.width, availableH / item.height, ix.util.UIScale(64)))

	local icon = vgui.GetControlTable("ixInventory").AddIcon(self, item:GetModel() or "models/props_junk/popcan01a.mdl",
		self.slot.x, self.slot.y, item.width, item.height, item:GetSkin(), item:GetBodygroups())

	if (!IsValid(icon)) then return end

	icon:SetPos(math.floor(left + (self:GetWide() - left - icon:GetWide()) * 0.5), math.floor(header + (self:GetTall() - header - icon:GetTall()) * 0.5))
	icon:SetHelixTooltip(function(tooltip)
		ix.hud.PopulateItemTooltip(tooltip, item)
	end)

	-- the slot is the background, and it shows what's equipped
	icon.Paint = function(this, w, h)
		this:ExtraPaint(w, h)
	end

	if (item.functions.Equip) then
		icon.PaintOver = function() end
	end

	local baseOnDrop = icon.OnDrop

	icon.OnDrop = function(this, bDragging, inventoryPanel, inventory, gridX, gridY)
		if (bDragging and IsValid(inventoryPanel) and inventoryPanel:IsAllEmpty(gridX, gridY, item.width, item.height, this)) then
			net.Start("ixEquipmentTake")
				net.WriteUInt(item.id, 32)
				net.WriteUInt(inventoryPanel.invID, 32)
				net.WriteUInt(gridX, 6)
				net.WriteUInt(gridY, 6)
			net.SendToServer()

			surface.PlaySound(MOVE_SOUND)
			return
		end

		-- into the world or onto another item
		baseOnDrop(this, bDragging, inventoryPanel, inventory, gridX, gridY)
	end

	self.icon = icon
end

-- What would happen if the item was dropped here: "combine", "put" or nil
function PANEL:GetDropAction(item)
	local current = self:GetItem()

	if (current) then
		return CanCombine(current, item) and "combine" or nil
	end

	if (self:GetParent().bOwn and !self:IsLocked() and ix.equipment.Accepts(self.slot, item)) then
		return "put"
	end
end

function PANEL:ReceiveDrop(panels, bDropped)
	local icon = panels[1]
	local item = IsValid(icon) and icon.itemTable

	if (!item or !bDropped or item.id == self.itemID) then return end

	local action = self:GetDropAction(item)

	if (action == "combine") then
		local current = self:GetItem()

		net.Start("ixInventoryAction")
			net.WriteString("combine")
			net.WriteUInt(current.id, 32)
			net.WriteUInt(self:GetParent().inventoryID, 32)
			net.WriteTable({item.id})
		net.SendToServer()

		surface.PlaySound(MOVE_SOUND)
	elseif (action == "put") then
		net.Start("ixEquipmentPut")
			net.WriteUInt(item.id, 32)
			net.WriteUInt(self.slot.index, 6)
		net.SendToServer()

		surface.PlaySound(MOVE_SOUND)
	elseif (self:GetParent().bOwn) then
		ix.util.NotifyLocalized(self:IsLocked() and "equipmentReplikaOnly" or self:GetItem() and "equipmentSlotFilled"
			or "equipmentWrongSlot")
	end
end

function PANEL:Paint(w, h)
	local scale = self:GetParent().scale
	local item = self:GetItem()
	local dragged = GetDraggedItem()
	local bLocked = self:IsLocked()
	local bAccepts = dragged and dragged.id != self.itemID and self:GetDropAction(dragged) != nil
	local bHovered = self:IsHovered() or self:IsChildHovered()

	-- white like a selected item in the game, and blinking while something that fits is being dragged
	if ((bAccepts and (bHovered or RealTime() % 0.8 < 0.4)) or (bHovered and !dragged and !bLocked)) then
		local box = self.slot.box

		-- the same boxes in white are in another image
		surface.SetMaterial(GetMaterial("menu_lit", scale))
		surface.SetDrawColor(255, 255, 255)
		surface.DrawTexturedRectUV(0, 0, w, h, box[1] / ART_W, box[2] / ART_H, (box[1] + box[3]) / ART_W, (box[2] + box[4]) / ART_H)
	end

	if (!item) then
		local header = self:GetHeaderHeight()

		DrawArtCentered(bLocked and "locked" or self.slot.icon, w * 0.5, header + (h - header) * 0.5, scale,
			bLocked and 255 or bAccepts and 160 or 70)
	end

	-- everything that doesn't fit steps back
	if (dragged and !bAccepts and dragged.id != self.itemID) then
		surface.SetDrawColor(0, 0, 0, 150)
		surface.DrawRect(0, 0, w, h)
	end
end

function PANEL:PaintOver(w, h)
	local item = self:GetItem()
	if (!item or item:GetData("equip") != true) then return end

	local material = GetMaterial("equipped")
	if (material:IsError()) then return end

	local header = self:GetHeaderHeight()
	local scale = math.max(math.floor((h - header - 4) / material:Height()), 1)
	local tabW, tabH = material:Width() * scale, math.min(material:Height() * scale, h - header - 2)

	surface.SetMaterial(material)
	surface.SetDrawColor(255, 255, 255)
	surface.DrawTexturedRect(1, h - tabH - 1, tabW, tabH)
end

vgui.Register("ixEquipmentSlot", PANEL, "Panel")

-- the drawing with all of them

PANEL = {}

function PANEL:Init()
	self.slotPanels = {}
	self.bOwn = true
	self.scale = 1

	for i, slot in ipairs(ix.equipment.slots) do
		local panel = self:Add("ixEquipmentSlot")
		panel:SetSlot(slot)

		self.slotPanels[i] = panel
	end

	self:FindInventory()
end

function PANEL:FindInventory()
	local inventory = ix.equipment.GetInventory(LocalPlayer():GetCharacter())

	self.inventoryID = inventory and inventory:GetID()
end

-- For the equipment of someone else
function PANEL:SetInventoryID(id)
	self.inventoryID = id
	self.bOwn = false
end

-- Shows the character model or the drawing, whichever is chosen in the options
function PANEL:UpdateModel()
	if (IsValid(self.model)) then
		self.model:Remove()
	end

	self.model = nil

	local inventoryPlugin = ix.plugin.Get("uirework_inventory")

	if (self.bOwn and inventoryPlugin and ix.option.Get("inventoryModel", false)) then
		self.model = inventoryPlugin:CreateInventoryModel(self)
		-- behind the slots
		self.model:SetZPos(-1)
	end

	self:InvalidateLayout()
end

-- The button in the corner, it names what it switches to
function PANEL:AddModelToggle()
	if (!ix.plugin.Get("uirework_inventory")) then return end

	local button = self:Add("DButton")
	button:SetText("")

	button.Paint = function(this, w, h)
		DrawArt(ix.option.Get("inventoryModel", false) and "button_image" or "button_model", 0, 0, self.scale)

		if (this:IsHovered()) then
			surface.SetDrawColor(255, 255, 255, 50)
			surface.DrawRect(0, 0, w, h)
		end
	end

	button.DoClick = function()
		surface.PlaySound("eternalis/ui/menu_select.wav")
		-- the option updates the panel when it changes
		ix.option.Set("inventoryModel", !ix.option.Get("inventoryModel", false))
	end

	self.toggle = button
end

function PANEL:Think()
	-- it's made when a character is loaded for the first time
	if (self.bOwn and !self.inventoryID) then
		self:FindInventory()
	end
end

-- puts a panel onto a part of the drawing
function PANEL:PlaceOnArt(panel, x, y, w, h)
	local scale = self.scale
	local left, top = math.floor(x * scale), math.floor(y * scale)

	panel:SetPos(self.artX + left, self.artY + top)
	panel:SetSize(math.floor((x + w) * scale) - left, math.floor((y + h) * scale) - top)
end

function PANEL:PerformLayout(w, h)
	self.scale = ix.equipment.GetArtScale(w, h)
	self.artX = math.floor((w - ART_W * self.scale) * 0.5)
	-- in line with the top of the inventory
	self.artY = 0

	for i, slot in ipairs(ix.equipment.slots) do
		self:PlaceOnArt(self.slotPanels[i], unpack(slot.box))
	end

	if (IsValid(self.model)) then
		self:PlaceOnArt(self.model, unpack(MODEL_AREA))
	end

	if (IsValid(self.toggle)) then
		local material = GetMaterial("button_model")

		self:PlaceOnArt(self.toggle, TOGGLE_X, TOGGLE_Y, material:Width(), material:Height())
	end
end

-- While hurt the image flickers between the intact and the broken one. It rests on one of them for a moment, the broken one
-- is more likely with more damage, and then quickly switches a few times
function PANEL:GetShownStage(health)
	if (health >= 1) then
		self.nextSwap = nil
		return 0
	end

	local time = RealTime()

	if (!self.nextSwap or time > self.nextSwap) then
		local stage = math.max(GetDamageStage(health), 1)

		if (self.nextSwap and self.swaps > 0) then
			self.swaps = self.swaps - 1
			-- sometimes it looks worse than it is
			self.shownStage = self.shownStage > 0 and 0 or math.min(stage + math.random(0, 1), #DAMAGE_STAGES)
			self.nextSwap = time + math.Rand(0.05, 0.14)
		else
			self.swaps = math.random(2, 5)
			self.shownStage = math.random() < 1 - health and stage or 0
			self.nextSwap = time + math.Rand(0.6, 2) * Lerp(health, 0.8, 2)
		end
	end

	return self.shownStage
end

-- Every now and then some rows of the image jump to the side, more and more often with more damage
function PANEL:DrawTears(name, damage)
	local time = RealTime()

	if (time > (self.nextTear or 0)) then
		self.tears = {}
		self.tearEnd = time + math.Rand(0.08, 0.2)
		self.nextTear = self.tearEnd + math.Rand(0.5, 1.5) * Lerp(damage, 5, 0.6)

		for i = 1, math.random(1, math.ceil(Lerp(damage, 1, 7))) do
			local height = math.random(2, math.ceil(Lerp(damage, 5, 20)))
			local offset = math.random(2, math.ceil(Lerp(damage, 3, 14)))

			self.tears[i] = {math.random(0, ART_H - height), height, math.random(2) == 1 and offset or -offset}
		end
	end

	if (!self.tears or time > self.tearEnd) then return end

	local material = GetMaterial(name, self.scale)
	if (material:IsError()) then return end

	local width = math.floor(ART_W * self.scale)

	for _, tear in ipairs(self.tears) do
		local y, height, offset = tear[1], tear[2], math.floor(tear[3] * self.scale)
		local top = math.floor(y * self.scale)
		local tall = math.floor((y + height) * self.scale) - top
		-- only the part that is still inside of the drawing
		local cut = math.abs(offset) / width
		local u1, u2 = offset < 0 and cut or 0, offset > 0 and 1 - cut or 1

		surface.SetDrawColor(18, 18, 18)
		surface.DrawRect(self.artX, self.artY + top, width, tall)

		surface.SetMaterial(material)
		surface.SetDrawColor(255, 255, 255)
		surface.DrawTexturedRectUV(self.artX + math.max(offset, 0), self.artY + top, width - math.abs(offset), tall,
			u1, y / ART_H, u2, (y + height) / ART_H)
	end
end

-- They slowly light up and fade, and pulse a little
function PANEL:DrawEyes(glow)
	-- already glowing if the menu is opened while hurt
	self.eyes = math.Approach(self.eyes or glow, glow, FrameTime() * EYES_SPEED)

	if (self.eyes <= 0) then return end

	local pulse = 0.75 + 0.25 * math.sin(RealTime() * 1.5)

	DrawArtCentered("eyes", self.artX + EYES_X * self.scale, self.artY + EYES_Y * self.scale, self.scale,
		255 * math.min(self.eyes * 1.2, 1) * pulse)
end

function PANEL:Paint(w, h)
	local name = "menu_model"
	local damage, eyes

	if (!IsValid(self.model)) then
		local inventory = ix.item.inventories[self.inventoryID]
		local owner = self.bOwn and LocalPlayer() or inventory and inventory:GetOwner()

		name = IsValid(owner) and owner:IsReplika() and "menu_replika" or "menu_gestalt"

		local health = IsValid(owner) and GetHealth(owner) or 1
		local stage = self:GetShownStage(health)

		damage = 1 - health
		eyes = math.Clamp(1 - health / DAMAGE_STAGES[1], 0, 1)

		if (stage > 0) then
			name = name .. "_" .. stage
		end
	end

	DrawArt(name, self.artX or 0, self.artY or 0, self.scale)

	-- not before the first layout
	if (!damage or !self.artX) then return end

	if (damage > 0) then
		self:DrawTears(name, damage)
	end

	self:DrawEyes(eyes)
end

vgui.Register("ixEquipment", PANEL, "EditablePanel")
