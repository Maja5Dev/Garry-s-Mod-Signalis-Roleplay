local PLUGIN = PLUGIN

PLUGIN.name = "Equipment"
PLUGIN.author = "Maya"
PLUGIN.description = "Slots next to the inventory for everything that is worn: headgear, armor, weapons, backpacks, modules and pockets."

ix.equipment = ix.equipment or {}

ix.lang.AddTable("english", {
	equipmentWear = "Put on",
	equipmentTakeOff = "Take off",
	equipmentWrongSlot = "That doesn't go there.",
	equipmentSlotFilled = "Something is already in that slot.",
	equipmentReplikaOnly = "Only Replikas can use this slot.",

	equipmentHead = "Head",
	equipmentHeadDesc = "Helmets, hats and halos.",
	equipmentFace = "Face",
	equipmentFaceDesc = "Glasses, gasmasks and night vision.",
	equipmentArmor = "Armor",
	equipmentArmorDesc = "Armor and protective suits.",
	equipmentBackpack = "Backpack",
	equipmentBackpackDesc = "Rucksacks, packs and pouches. Drop an item on a worn one to put it inside.",
	equipmentInjector = "Injector",
	equipmentInjectorDesc = "An autoinjector, activates on system failure.",
	equipmentBack = "Back",
	equipmentBackDesc = "A long weapon, or a second backpack.",
	equipmentSidearm = "Sidearm",
	equipmentSidearmDesc = "A pistol or revolver.",
	equipmentModule = "Module",
	equipmentModuleDesc = "A Replika module, like a flashlight or radio receiver.",
	equipmentId = "ID",
	equipmentIdDesc = "An identification card.",
	equipmentRadio = "Radio",
	equipmentRadioDesc = "A walkie talkie or another handheld radio.",
	equipmentKeys = "Keyring",
	equipmentKeysDesc = "A key or key card.",
	equipmentKeysPut = "Put on keyring",
	equipmentKeysTake = "Take off keyring",
	equipmentAmmo = "Ammo",
	equipmentAmmoDesc = "Rounds in your guns, spare rounds to reload with, and rounds in boxes that aren't loaded yet.",
	equipmentAmmoLine = "%s: %d in the gun, %d spare, %d in boxes",
	equipmentPocketLeft = "Pocket L",
	equipmentPocketRight = "Pocket R",
	equipmentPocketDesc = "Any small item, up to two spaces big."
})

-- Every slot is a square of cells in one hidden inventory, big enough for the biggest item. That way Helix saves, syncs
-- and deletes worn items like all others. Items are saved with the position of their slot, so new slots go at the end.
local CELL = 8
local COLUMNS = 5
-- there used to be more slots, and Helix doesn't load items that are saved outside of the inventory
local MIN_ROWS = 5

local MAX_POCKET_SPACE = 2

local function AcceptsPocket(item)
	local slots = ix.equipment.GetSlotNames(item)

	return item.width * item.height <= MAX_POCKET_SPACE and !(slots and (slots.backpack or slots.back))
end

-- name: what items use as ITEM.equipSlot
-- box: where its box is in the drawing of the menu (materials/ui/equipment/menu_*.png), as x, y, width, height in its pixels
-- bWorn: items in here are equipped, other slots just hold them
-- bReplika: only for Replikas
ix.equipment.slots = {
	{name = "head", phrase = "equipmentHead", icon = "head", box = {6, 26, 58, 56}, bWorn = true},
	{name = "face", phrase = "equipmentFace", icon = "face", box = {236, 26, 58, 56}, bWorn = true},
	{name = "armor", phrase = "equipmentArmor", icon = "armor", box = {6, 90, 58, 56}, bWorn = true},
	{name = "backpack", phrase = "equipmentBackpack", icon = "backpack", box = {236, 154, 58, 56}, bWorn = true},
	{name = "injector", phrase = "equipmentInjector", icon = "injector", box = {6, 154, 58, 56}, bWorn = true,
		bReplika = true},
	{name = "back", phrase = "equipmentBack", icon = "back", box = {166, 318, 128, 56}, bWorn = true},
	{name = "sidearm", phrase = "equipmentSidearm", icon = "sidearm", box = {6, 318, 84, 56}, bWorn = true},
	{name = "module", phrase = "equipmentModule", icon = "module", box = {236, 90, 58, 56}, bWorn = true,
		bReplika = true},
	{name = "pocketLeft", phrase = "equipmentPocketLeft", description = "equipmentPocketDesc", icon = "pocket",
		box = {6, 218, 58, 56}, Accepts = AcceptsPocket},
	{name = "pocketRight", phrase = "equipmentPocketRight", description = "equipmentPocketDesc", icon = "pocket",
		box = {236, 218, 58, 56}, Accepts = AcceptsPocket},
	{name = "id", phrase = "equipmentId", icon = "id", box = {96, 318, 64, 56}, bWorn = true},
	{name = "radio", phrase = "equipmentRadio", icon = "radio", box = {6, 384, 72, 56}, bWorn = true},
	{name = "keys", phrase = "equipmentKeys", icon = "key", box = {84, 384, 40, 43}, bWorn = true}
}

for i, slot in ipairs(ix.equipment.slots) do
	slot.index = i
	slot.x = ((i - 1) % COLUMNS) * CELL + 1
	slot.y = math.floor((i - 1) / COLUMNS) * CELL + 1
end

ix.inventory.Register("equipment", COLUMNS * CELL,
	math.max(math.ceil(#ix.equipment.slots / COLUMNS), MIN_ROWS) * CELL)

local OUTFIT_SLOTS = {
	hat = "head",
	halo = "head",
	mask = "face",
	glasses = "face",
	body = "armor"
}

local WEAPON_SLOTS = {
	sidearm = "sidearm",
	secondary = "sidearm",
	primary = "back",
	melee = "back",
	tool = "back"
}

-- The worn slots an item goes in as a {name = true} table, or nil. Set ITEM.equipSlot to a name or a list of names to
-- choose, or to false for none. Outfits and weapons are sorted by their category if it isn't set.
function ix.equipment.GetSlotNames(item)
	local names = item.equipSlot

	if (names == nil) then
		if (item.isWeapon) then
			-- a cigarette is a weapon too, but nobody carries one on their back
			names = item.width * item.height > 1 and WEAPON_SLOTS[item.weaponCategory]
		else
			names = OUTFIT_SLOTS[item.outfitCategory]
		end
	end

	if (!names) then return end

	if (isstring(names)) then
		return {[names] = true}
	end

	local result = {}

	for _, name in ipairs(names) do
		result[name] = true
	end

	return result
end

function ix.equipment.Accepts(slot, item)
	if (slot.Accepts) then
		return slot.Accepts(item)
	end

	local names = ix.equipment.GetSlotNames(item)

	return names != nil and names[slot.name] == true
end

function ix.equipment.CanUseSlot(slot, client)
	return !slot.bReplika or (IsValid(client) and client:IsReplika())
end

function ix.equipment.IsEquipment(inventory)
	return inventory != nil and inventory.vars != nil and inventory.vars.isEquipment == true
end

function ix.equipment.GetInventory(character)
	if (!character) then return end

	for _, inventory in ipairs(character:GetInventory(true)) do
		-- it's a number until it's loaded
		if (istable(inventory) and ix.equipment.IsEquipment(inventory)) then
			return inventory
		end
	end
end

-- The equipment that belongs to a character's main inventory
function ix.equipment.GetFor(inventory)
	local vars = inventory.vars

	if (!inventory.owner or !vars or vars.isBag or vars.isEquipment) then return end

	return ix.equipment.GetInventory(ix.char.loaded[inventory.owner])
end

function ix.equipment.GetItem(inventory, slot)
	local item = inventory:GetItemAt(slot.x, slot.y)

	-- it's true while a new item is being made
	return istable(item) and item or nil
end

function ix.equipment.GetSlot(item)
	local inventory = ix.item.inventories[item.invID]

	if (!ix.equipment.IsEquipment(inventory)) then return end

	for _, slot in ipairs(ix.equipment.slots) do
		local other = ix.equipment.GetItem(inventory, slot)

		if (other and other.id == item.id) then
			return slot
		end
	end
end

-- The first empty slot where the client could wear the item
function ix.equipment.FindSlot(client, item)
	local inventory = ix.equipment.GetInventory(client:GetCharacter())
	if (!inventory) then return end

	for _, slot in ipairs(ix.equipment.slots) do
		if (slot.bWorn and !ix.equipment.GetItem(inventory, slot) and ix.equipment.CanUseSlot(slot, client)
			and ix.equipment.Accepts(slot, item)) then
			return slot
		end
	end
end

-- Armor, gasmasks, weapons and so on are all looked for in the main inventory, so what's worn has to count as part of it.
-- The originals are kept on the class so a Lua refresh doesn't wrap the wrapper.
local INVENTORY = ix.meta.inventory

INVENTORY.ixBaseGetItems = INVENTORY.ixBaseGetItems or INVENTORY.GetItems
INVENTORY.ixBaseFindEmptySlot = INVENTORY.ixBaseFindEmptySlot or INVENTORY.FindEmptySlot
INVENTORY.ixBaseCanItemFit = INVENTORY.ixBaseCanItemFit or INVENTORY.CanItemFit

function INVENTORY:GetItems(onlyMain)
	local items = self:ixBaseGetItems(onlyMain)
	local equipment = ix.equipment.GetFor(self)

	if (equipment) then
		for id, item in pairs(equipment:ixBaseGetItems(onlyMain)) do
			items[id] = item
		end
	end

	return items
end

function INVENTORY:FindEmptySlot(w, h, onlyMain)
	-- nothing may end up in a slot by itself
	if (ix.equipment.IsEquipment(self)) then return end

	local x, y, bag = self:ixBaseFindEmptySlot(w, h, onlyMain)

	if (x or onlyMain == true) then
		return x, y, bag
	end

	-- picked up items also go into a backpack that is worn
	local equipment = ix.equipment.GetFor(self)
	if (!equipment) then return end

	for _, slot in ipairs(ix.equipment.slots) do
		local item = slot.bWorn and ix.equipment.GetItem(equipment, slot)
		local inventory = item and item.isBag and item.GetInventory and item:GetInventory()

		if (inventory) then
			x, y = inventory:FindEmptySlot(w, h)

			if (x) then
				return x, y, inventory
			end
		end
	end
end

-- Helix would let clients move things to any cell, slots are only changed by this plugin
function INVENTORY:CanItemFit(...)
	if (ix.equipment.IsEquipment(self)) then
		return false
	end

	return self:ixBaseCanItemFit(...)
end

local function IsOwnEquipment(client, item)
	local inventory = ix.equipment.GetInventory(client:GetCharacter())

	return inventory != nil and item.invID == inventory:GetID()
end

-- Helix only allows it in the main inventory
function PLUGIN:CanPlayerEquipItem(client, item)
	if (IsOwnEquipment(client, item)) then
		return true
	end
end

function PLUGIN:CanPlayerUnequipItem(client, item)
	if (IsOwnEquipment(client, item)) then
		return true
	end
end

-- Backpacks have nothing to equip, so they get their own options
local function AddWearFunctions(item)
	local bKey = ix.equipment.GetSlotNames(item).keys

	item.functions.EquipmentWear = {
		name = bKey and "equipmentKeysPut" or "equipmentWear",
		icon = "icon16/tick.png",
		OnRun = function(itemTable)
			local client = itemTable.player
			local slot = ix.equipment.FindSlot(client, itemTable)

			if (slot) then
				ix.equipment.Place(client, itemTable, slot)
			end

			return false
		end,
		OnCanRun = function(itemTable)
			local client = itemTable.player

			return !IsValid(itemTable.entity) and IsValid(client) and !IsOwnEquipment(client, itemTable)
				and itemTable.invID == client:GetCharacter():GetInventory():GetID()
				and ix.equipment.FindSlot(client, itemTable) != nil
		end
	}

	item.functions.EquipmentTakeOff = {
		name = bKey and "equipmentKeysTake" or "equipmentTakeOff",
		icon = "icon16/cross.png",
		OnRun = function(itemTable)
			if (!ix.equipment.MoveToInventory(itemTable.player, itemTable)) then
				itemTable.player:NotifyLocalized("noFit")
			end

			return false
		end,
		OnCanRun = function(itemTable)
			local client = itemTable.player

			return !IsValid(itemTable.entity) and IsValid(client) and IsOwnEquipment(client, itemTable)
		end
	}
end

local function SetupItem(item)
	if (!ix.equipment.GetSlotNames(item)) then return end

	if (!item.functions.Equip) then
		AddWearFunctions(item)
	elseif (SERVER) then
		ix.equipment.WrapFunctions(item)
	end
end

-- Items made in game, see the item forge plugin
function PLUGIN:ItemForged(item)
	SetupItem(item)
end

function PLUGIN:InitializedPlugins()
	-- other plugins still make items in this hook
	timer.Simple(0, function()
		for _, item in pairs(ix.item.list) do
			SetupItem(item)
		end
	end)

	if (CLIENT) then
		self:ExtendStorageView()
	end
end

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
