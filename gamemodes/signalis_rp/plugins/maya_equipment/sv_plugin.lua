local PLUGIN = PLUGIN

util.AddNetworkString("ixEquipmentPut")
util.AddNetworkString("ixEquipmentTake")

for _, fileName in ipairs(file.Find("materials/ui/equipment/*.png", "GAME")) do
	resource.AddSingleFile("materials/ui/equipment/" .. fileName)
end

local INVENTORY = ix.meta.inventory

INVENTORY.ixBaseAdd = INVENTORY.ixBaseAdd or INVENTORY.Add
INVENTORY.ixBaseSync = INVENTORY.ixBaseSync or INVENTORY.Sync

function INVENTORY:Add(...)
	if (ix.equipment.IsEquipment(self) and !self.bPlacing) then
		return false, "notAllowed"
	end

	return self:ixBaseAdd(...)
end

-- Lets items that are already equipped move into their slot
function INVENTORY:OnAuthorizeTransfer()
	return ix.equipment.IsEquipment(self) and self.bPlacing == true
end

-- Whoever searches someone also gets to see what they're wearing
function INVENTORY:Sync(receiver, ...)
	self:ixBaseSync(receiver, ...)

	if (self.storageInfo) then
		local equipment = ix.equipment.GetFor(self)

		if (equipment) then
			equipment:ixBaseSync(receiver)
		end
	end
end

ix.storage.ixBaseAddReceiver = ix.storage.ixBaseAddReceiver or ix.storage.AddReceiver
ix.storage.ixBaseRemoveReceiver = ix.storage.ixBaseRemoveReceiver or ix.storage.RemoveReceiver

function ix.storage.AddReceiver(client, inventory, ...)
	-- before it's synced
	local equipment = inventory.storageInfo and ix.equipment.GetFor(inventory)

	if (equipment) then
		equipment:AddReceiver(client)
	end

	return ix.storage.ixBaseAddReceiver(client, inventory, ...)
end

function ix.storage.RemoveReceiver(client, inventory, ...)
	local equipment = ix.equipment.GetFor(inventory)
	local character = client:GetCharacter()

	if (equipment and (!character or character:GetID() != equipment.owner)) then
		equipment:RemoveReceiver(client)
	end

	return ix.storage.ixBaseRemoveReceiver(client, inventory, ...)
end

-- Helix marks every inventory that has a type as a bag, and bags can't hold other bags
local function MarkEquipment(inventory)
	inventory.vars.isBag = nil
	inventory.vars.isEquipment = true
end

function PLUGIN:PrePlayerLoadedCharacter(client, character)
	for _, inventory in ipairs(character:GetInventory(true)) do
		if (istable(inventory) and inventory.vars and inventory.vars.isBag == "equipment") then
			MarkEquipment(inventory)
		end
	end
end

-- Items that were equipped before there were slots, or while the slot was in use
local function FillSlots(client, character)
	for _, item in pairs(character:GetInventory():ixBaseGetItems(true)) do
		if (item:GetData("equip") != true) then continue end

		local slot = ix.equipment.FindSlot(client, item)

		if (slot) then
			ix.equipment.Place(client, item, slot)
		end
	end
end

-- Items in a slot that doesn't exist anymore, the keyring used to hold more keys
local function EmptyOldSlots(client, character)
	for _, item in pairs(ix.equipment.GetInventory(character):ixBaseGetItems(true)) do
		if (ix.equipment.GetSlot(item)) then continue end

		local slot = ix.equipment.FindSlot(client, item)

		-- without space it stays there until the next time
		if (slot) then
			ix.equipment.Place(client, item, slot)
		else
			ix.equipment.MoveToInventory(client, item)
		end
	end
end

-- Not earlier, the client expects the main inventory to arrive first
function PLUGIN:PlayerLoadedCharacter(client, character)
	if (ix.equipment.GetInventory(character)) then
		EmptyOldSlots(client, character)
		FillSlots(client, character)
		return
	end

	if (character.bMakingEquipment) then return end
	character.bMakingEquipment = true

	ix.inventory.New(character:GetID(), "equipment", function(inventory)
		character.bMakingEquipment = nil

		MarkEquipment(inventory)
		table.insert(character:GetInventory(true), inventory)

		-- they could have switched or left while the database was busy
		if (IsValid(client) and client:GetCharacter() == character) then
			inventory:AddReceiver(client)
			inventory:Sync(client)

			FillSlots(client, character)
		end
	end)
end

-- Moves an item from one slot to another
local function MoveBetweenSlots(inventory, item, slot)
	local oldX, oldY = item.gridX, item.gridY

	for x = 0, item.width - 1 do
		for y = 0, item.height - 1 do
			inventory.slots[oldX + x][oldY + y] = nil
		end
	end

	for x = 0, item.width - 1 do
		inventory.slots[slot.x + x] = inventory.slots[slot.x + x] or {}

		for y = 0, item.height - 1 do
			inventory.slots[slot.x + x][slot.y + y] = item
		end
	end

	item.gridX, item.gridY = slot.x, slot.y

	net.Start("ixInventoryMove")
		net.WriteUInt(inventory:GetID(), 32)
		net.WriteUInt(item:GetID(), 32)
		net.WriteUInt(oldX, 6)
		net.WriteUInt(oldY, 6)
		net.WriteUInt(slot.x, 6)
		net.WriteUInt(slot.y, 6)
		-- never rotated in a slot
		net.WriteBool(false)
	net.Send(inventory:GetReceivers())

	local query = mysql:Update("ix_items")
		query:Update("x", slot.x)
		query:Update("y", slot.y)
		query:Where("item_id", item:GetID())
	query:Execute()
end

-- Puts an item into a slot of the client without equipping it. Returns whether it worked, and why not
function ix.equipment.Place(client, item, slot)
	local inventory = ix.equipment.GetInventory(client:GetCharacter())

	if (!inventory) then
		return false, "unknownError"
	elseif (!ix.equipment.CanUseSlot(slot, client)) then
		return false, "equipmentReplikaOnly"
	elseif (!ix.equipment.Accepts(slot, item)) then
		return false, "equipmentWrongSlot"
	elseif (ix.equipment.GetItem(inventory, slot)) then
		return false, "equipmentSlotFilled"
	end

	if (item.invID == inventory:GetID()) then
		MoveBetweenSlots(inventory, item, slot)
		return true
	end

	inventory.bPlacing = true
		local bSuccess, fault = item:Transfer(inventory:GetID(), slot.x, slot.y, client, nil, nil, false)
	inventory.bPlacing = nil

	return bSuccess, fault
end

-- Moves an item out of its slot. Not into bags, a backpack would end up inside of itself
function ix.equipment.MoveToInventory(client, item)
	local inventory = client:GetCharacter():GetInventory()
	local x, y, _, bRotated = inventory:FindItemSlot(item, nil, true)

	if (!x) then
		return false, "noFit"
	end

	return item:Transfer(inventory:GetID(), x, y, client, nil, nil, bRotated)
end

-- Puts an item into a slot and equips it with the callback. If that doesn't work it goes back to where it was
local function PlaceAndEquip(client, item, slot, callback)
	local oldInventory, oldX, oldY, bOldRotated = item.invID, item.gridX, item.gridY, item:IsRotated()
	local oldSlot = ix.equipment.GetSlot(item)
	local bSuccess, fault = ix.equipment.Place(client, item, slot)

	if (!bSuccess) then
		client:NotifyLocalized(fault or "unknownError")
		return
	end

	if (item:GetData("equip") == true) then return end

	callback()

	-- weapons that break when they're equipped are gone
	if (!ix.item.instances[item.id] or item:GetData("equip") == true) then return end

	if (oldSlot) then
		ix.equipment.Place(client, item, oldSlot)
	else
		item:Transfer(oldInventory, oldX, oldY, client, nil, nil, bOldRotated)
	end
end

-- The normal options to equip and unequip also move items in and out of the slots
function ix.equipment.WrapFunctions(item)
	local equip, unequip = item.functions.Equip, item.functions.EquipUn

	equip.ixBaseOnRun = equip.ixBaseOnRun or equip.OnRun

	equip.OnRun = function(itemTable, data)
		local client = itemTable.player
		local current = ix.equipment.GetSlot(itemTable)
		local slot = !(current and current.bWorn) and ix.equipment.FindSlot(client, itemTable)

		-- without a free slot they are still worn from the inventory, like a second module
		if (!slot) then
			return equip.ixBaseOnRun(itemTable, data)
		end

		PlaceAndEquip(client, itemTable, slot, function()
			itemTable.player = client
			equip.ixBaseOnRun(itemTable, data)
		end)

		return false
	end

	if (!unequip) then return end

	unequip.ixBaseOnRun = unequip.ixBaseOnRun or unequip.OnRun

	unequip.OnRun = function(itemTable, data)
		local client = itemTable.player
		local result = unequip.ixBaseOnRun(itemTable, data)
		local slot = ix.equipment.GetSlot(itemTable)

		-- stays in the slot if there's no space for it
		if (slot and slot.bWorn and !itemTable.bKeepInSlot and itemTable:GetData("equip") != true) then
			ix.equipment.MoveToInventory(client, itemTable)
		end

		return result
	end
end

-- Unequips an item but leaves it where it is, returns whether it's off
local function UnequipInPlace(client, item)
	if (item:GetData("equip") != true) then return true end

	item.bKeepInSlot = true
		ix.item.PerformInventoryAction(client, "EquipUn", item.id, item.invID, {})
	item.bKeepInSlot = nil

	return item:GetData("equip") != true
end

local function HasAccess(client, inventory)
	return inventory.owner == client:GetCharacter():GetID() or inventory:OnCheckAccess(client)
end

-- The item with that ID if the client can move it, and the inventory it's in
local function GetMovableItem(client, itemID)
	local item = ix.item.instances[itemID]
	local inventory = item and item.invID and item.invID > 0 and ix.item.inventories[item.invID]

	if (!inventory or !client:GetCharacter() or !HasAccess(client, inventory)) then return end
	if (hook.Run("CanPlayerInteractItem", client, "equipment", item, {}) == false) then return end

	return item, inventory
end

net.Receive("ixEquipmentPut", function(length, client)
	local item, inventory = GetMovableItem(client, net.ReadUInt(32))
	local slot = ix.equipment.slots[net.ReadUInt(6)]

	if (!item or !slot) then return end

	local bOwn = inventory.owner == client:GetCharacter():GetID()
	local bEquipped = item:GetData("equip") == true

	-- not off of someone who is being searched
	if (bEquipped and !bOwn) then
		client:NotifyLocalized("notAllowed")
		return
	end

	if (slot.bWorn and item.functions.Equip) then
		PlaceAndEquip(client, item, slot, function()
			ix.item.PerformInventoryAction(client, "Equip", item.id, item.invID, {})
		end)

		return
	end

	-- only take it off if it can go there
	if (bEquipped) then
		local equipment = ix.equipment.GetInventory(client:GetCharacter())

		if (!equipment or !ix.equipment.Accepts(slot, item) or ix.equipment.GetItem(equipment, slot)
			or !UnequipInPlace(client, item)) then
			client:NotifyLocalized("notAllowed")
			return
		end
	end

	local bSuccess, fault = ix.equipment.Place(client, item, slot)

	if (!bSuccess) then
		client:NotifyLocalized(fault or "unknownError")
	end
end)

net.Receive("ixEquipmentTake", function(length, client)
	local item, equipment = GetMovableItem(client, net.ReadUInt(32))
	local inventory = ix.item.inventories[net.ReadUInt(32)]
	local x, y, bRotated = net.ReadUInt(6), net.ReadUInt(6), net.ReadBool()

	if (!item or !ix.equipment.IsEquipment(equipment)) then return end

	-- the world is inventory 0, and slots aren't changed by this
	if (!inventory or inventory:GetID() == 0 or ix.equipment.IsEquipment(inventory) or !HasAccess(client, inventory)) then return end

	if (!inventory:CanItemFit(x, y, item:GetSize(bRotated))) then
		client:NotifyLocalized("noFit")
		return
	end

	local bEquipped = item:GetData("equip") == true

	if (bEquipped and (equipment.owner != client:GetCharacter():GetID() or !UnequipInPlace(client, item))) then
		client:NotifyLocalized("notAllowed")
		return
	end

	local bSuccess, fault = item:Transfer(inventory:GetID(), x, y, client, nil, nil, bRotated)

	if (!bSuccess) then
		client:NotifyLocalized(fault or "unknownError")

		if (bEquipped) then
			ix.item.PerformInventoryAction(client, "Equip", item.id, item.invID, {})
		end
	end
end)
