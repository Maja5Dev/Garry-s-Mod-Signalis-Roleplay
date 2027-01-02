local PLUGIN = PLUGIN

local mainInventoryFrame = 0

-- A container's inventory belongs to the item that holds its id, so look for that item.
local function IsContainerInventory(inventory)
	local id = inventory and inventory:GetID()

	if (!id) then
		return false
	end

	for _, item in pairs(ix.item.instances) do
		if (item.isBag and item:GetData("id") == id) then
			return true
		end
	end

	return false
end

-- Helix plays functions[action].sound itself when the option is clicked, so menu-only actions just need it set
function PLUGIN:AddMenuSounds(item)
	for action, bases in pairs(self.menuSounds) do
		local soundKey = bases[item.base]
		local func = item.functions[action]

		if (soundKey and func and func.sound == nil) then
			func.sound = self.uiSounds[soundKey]
		end
	end
end

-- Items made in game, see the item forge plugin
function PLUGIN:ItemForged(item)
	self:AddMenuSounds(item)
end

function PLUGIN:InitializedPlugins()
	local uiSounds = self.uiSounds

	for _, item in pairs(ix.item.list) do
		self:AddMenuSounds(item)
	end

	-- Inventory panels have no open, close or move hooks, so extend the panel classes. The originals are kept on the
	-- class so a Lua refresh wraps them again instead of wrapping the wrapper.
	local inventoryPanel = vgui.GetControlTable("ixInventory")

	inventoryPanel.ixBaseSetInventory = inventoryPanel.ixBaseSetInventory or inventoryPanel.SetInventory
	inventoryPanel.ixBaseOnRemove = inventoryPanel.ixBaseOnRemove or inventoryPanel.OnRemove

	function inventoryPanel:SetInventory(inventory, bFitParent)
		self:ixBaseSetInventory(inventory, bFitParent)

		local character = LocalPlayer():GetCharacter()

		-- The inventory tab reopens every bag in the same frame as the main inventory ("openBags"), and those
		-- shouldn't sound like a box being opened each time the menu comes up
		if (character and inventory == character:GetInventory()) then
			mainInventoryFrame = FrameNumber()
		elseif (!self.ixContainerSounds and FrameNumber() != mainInventoryFrame and IsContainerInventory(inventory)) then
			self.ixContainerSounds = true
			surface.PlaySound(table.Random(uiSounds.containerOpen))
		end
	end

	function inventoryPanel:OnRemove()
		self:ixBaseOnRemove()

		if (self.ixContainerSounds) then
			surface.PlaySound(table.Random(uiSounds.containerClose))
		end
	end

	local iconPanel = vgui.GetControlTable("ixItemIcon")

	iconPanel.ixBaseMove = iconPanel.ixBaseMove or iconPanel.Move

	function iconPanel:Move(newX, newY, givenInventory, bNoSend, bRotated)
		local oldX, oldY, oldParent, bOldRotated = self.gridX, self.gridY, self:GetParent(), self.bRotated

		self:ixBaseMove(newX, newY, givenInventory, bNoSend, bRotated)

		-- bNoSend means the server moved it; a refused move leaves the icon where it was
		if (bNoSend or self:GetParent() != givenInventory or self.gridX != newX or self.gridY != newY) then
			return
		end

		if (oldParent != givenInventory) then
			surface.PlaySound(uiSounds.moveToInventory)
		elseif (oldX != newX or oldY != newY or bOldRotated != self.bRotated) then
			surface.PlaySound(uiSounds.moveItem)
		end
	end
end
