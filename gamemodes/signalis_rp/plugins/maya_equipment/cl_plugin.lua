local PLUGIN = PLUGIN

-- the most of the screen's width the drawing can take
local MENU_WIDTH = 0.235

function PLUGIN:MenuSubpanelCreated(name, subpanel)
	if (name != "inv") then return end

	local panel = subpanel:Add("ixEquipment")
	panel:Dock(RIGHT)
	panel:SetWide((ix.equipment.GetArtSize(math.max(ScrW() * MENU_WIDTH, 400), subpanel:GetTall())))
	-- docked before the items, which fill what's left
	panel:SetZPos(-1)

	panel:AddModelToggle()
	panel:UpdateModel()

	ix.gui.equipment = panel

	subpanel:InvalidateLayout(true)

	if (IsValid(ix.gui.menuInventoryContainer)) then
		ix.gui.menuInventoryContainer:Layout()
	end
end

-- Shows what someone wears next to their inventory while they're being searched
function PLUGIN:ExtendStorageView()
	local storageView = vgui.GetControlTable("ixStorageView")

	storageView.ixBaseSetStorageInventory = storageView.ixBaseSetStorageInventory or storageView.SetStorageInventory

	function storageView:SetStorageInventory(inventory)
		self:ixBaseSetStorageInventory(inventory)

		local equipment = ix.equipment.GetFor(inventory)
		if (!equipment) then return end

		local width = math.Clamp(self.storageInventory:GetX() - 8, 240, math.max(ScrW() * MENU_WIDTH, 240))

		local panel = self:Add("ixEquipment")
		panel:SetSize(ix.equipment.GetArtSize(width, ScrH() - 32))
		panel:SetPos(math.max(self.storageInventory:GetX() - panel:GetWide() - 4, 4), (ScrH() - panel:GetTall()) * 0.5)
		panel:SetInventoryID(equipment:GetID())
		panel:MakePopup()
		-- the search is closed with the buttons of the inventories
		panel:SetKeyboardInputEnabled(false)
	end
end
