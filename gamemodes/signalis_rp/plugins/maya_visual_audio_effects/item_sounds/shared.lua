-- Item sounds: Signalis sounds for taking, dropping, equipping, opening and moving items.

local PLUGIN = PLUGIN

local INTERACT = "eternalis/items/interact/"

-- Every sound this plugin plays. Each entry becomes a "MayaItem.<key>" soundscript so variants are picked at random.
PLUGIN.sounds = {
	lift = {INTERACT .. "item_lift.wav"},
	put = {INTERACT .. "item_put.wav"},
	metalTake = {"eternalis/environment/mechanics/metal/take.wav"},
	metalDrop = {"eternalis/environment/mechanics/metal/drop.wav"},
	ammoTake = {"items/ammo_pickup.wav"},
	medicalTake = {"items/smallmedkit1.wav"},
	cardTake = {INTERACT .. "card_remove.wav"},
	cardDrop = {
		"eternalis/environment/mechanics/card/put_card_01.wav",
		"eternalis/environment/mechanics/card/put_card_02.wav",
		"eternalis/environment/mechanics/card/put_card_03.wav",
		"eternalis/environment/mechanics/card/put_card_04.wav"
	},
	paperTake = {"eternalis/signalis_ui/page_turn.wav"},
	paperDrop = {INTERACT .. "page_turn2.wav"},
	equip = {"eternalis/items/equip.wav"},
	clothes = {"eternalis/environment/mechanics/uniform/wear_clothes.wav"},
	envelopeOpen = {INTERACT .. "page_turn2.wav"},
	envelopeSeal = {INTERACT .. "case_close.wav"},
    peelLabel = {INTERACT .. "bandage_open.wav"},
    changeLabel = {INTERACT .. "item_lift.wav"},
	switch = {INTERACT .. "switch.wav"},
	slice = {"eternalis/environment/mechanics/metal/sharp.wav"},
	peel = {"eternalis/environment/mechanics/metal/unhook.wav"},
	write = {"eternalis/signalis_ui/keyboard_tap.wav"},
	bottle = {"eternalis/environment/mechanics/bottle/bottle_open.wav"},
	eat = {"foodsounds/eating2.wav", "foodsounds/eating3.wav"},
	drink = {"foodsounds/drinking.wav", "foodsounds/drinking2.wav"}
}

-- Played only to the player using the inventory UI.
PLUGIN.uiSounds = {
	containerOpen = {INTERACT .. "storagebox_open_a.wav", INTERACT .. "storagebox_open_b.wav", INTERACT .. "storagebox_open_c.wav"},
	containerClose = {INTERACT .. "storagebox_close_a.wav", INTERACT .. "storagebox_close_b.wav", INTERACT .. "storagebox_close_c.wav"},
	moveItem = "eternalis/ui/menu_select.wav",
	moveToInventory = INTERACT .. "item_put.wav",
	read = INTERACT .. "page_turn2.wav",
	write = "eternalis/signalis_ui/keyboard_tap.wav"
}

-- Sounds for picking an item up from the world and dropping it, by item base.
PLUGIN.transferSounds = {
	default = {take = "lift", drop = "put"},
	base_weapons = {take = "metalTake", drop = "metalDrop"},
	base_ammo = {take = "ammoTake", drop = "metalDrop"},
	base_medical = {take = "medicalTake", drop = "put"},
	base_tools = {take = "metalTake", drop = "metalDrop"},
	base_technical = {take = "metalTake", drop = "metalDrop"},
	base_gas = {take = "metalTake", drop = "metalDrop"},
	base_keys = {take = "metalTake", drop = "metalDrop"},
	base_cards = {take = "cardTake", drop = "cardDrop"},
	base_id_cards = {take = "cardTake", drop = "cardDrop"},
	base_writing = {take = "paperTake", drop = "paperDrop"}
}

-- Item actions that have no sound of their own yet, by action and item base. Actions that already play a sound
-- (weapons, ammo, medical Apply, radios, modules) are left out on purpose so nothing plays twice.
PLUGIN.actionSounds = {
	Eat = {base_food = "eat"},
	Drink = {base_drinkable = "drink"},
	Slice = {base_food = "slice"},
	Activate = {base_technical = "switch"},
	Open = {base_containers = "envelopeOpen"},
	Seal = {base_containers = "envelopeSeal"},
	PeelLabel = {base_medical = "peelLabel"},
	ChangeLabel = {base_medical = "changeLabel"},
	TransferPills = {base_medical = "bottle"},
	Test = {base_tools = "bottle"},
	Equip = {base_outfit = "clothes", base_pacoutfit = "clothes", base_medical = "equip"},
	EquipUn = {base_outfit = "clothes", base_pacoutfit = "clothes", base_medical = "equip"}
}

-- Per-item exceptions, by item uniqueID. Items can also set ITEM.interactSounds themselves, which wins over all of
-- these. A value of false silences that action.
PLUGIN.itemSounds = {}

-- Menu entries that only open a UI, so Helix plays these itself when the option is clicked.
PLUGIN.menuSounds = {
	View = {base_writing = "read"},
	Edit = {base_writing = "write"},
	SetTitle = {base_writing = "write"},
	InkWrite = {base_writing = "write"},
	EditName = {base_id_cards = "write"},
	UpdateIssueDate = {base_id_cards = "write"},
	combine = {base_containers = "moveToInventory", base_bags = "moveToInventory"}
}

for key, files in pairs(PLUGIN.sounds) do
	sound.Add({
		name = "MayaItem." .. key,
		channel = CHAN_AUTO,
		volume = 0.8,
		level = 60,
		pitch = {97, 103},
		sound = files
	})
end

-- Returns the sound key for an action on an item, or nil when it should stay silent.
function PLUGIN:GetItemSound(item, action)
	local override = item.interactSounds and item.interactSounds[action]

	if (override == nil) then
		override = self.itemSounds[item.uniqueID] and self.itemSounds[item.uniqueID][action]
	end

	if (override != nil) then
		return override or nil
	end

	if (action == "take" or action == "drop") then
		return (self.transferSounds[item.base] or self.transferSounds.default)[action]
	end

	return self.actionSounds[action] and self.actionSounds[action][item.base]
end
