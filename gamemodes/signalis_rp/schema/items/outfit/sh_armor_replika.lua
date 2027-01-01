
ITEM.name = "Replika Armor"
ITEM.description = "Armor plating fitted to the frame of one Replika, with bullet-resistant ceramic plates."
ITEM.category = "Clothing"
ITEM.model = "models/eternalis/items/equipment/stcr_armor.mdl"
ITEM.outfitCategory = "body"

ITEM.bodyGroups = ix.class.GetArmorEquipped
ITEM.bodyGroupsUnequipped = ix.class.GetArmorUnequipped

ITEM.weight = 4

ITEM.width = 2
ITEM.height = 2

local CLASSES = {
	replika_adlr = true,
	replika_adlr_loyalist = true,
	replika_imperial = true,
	replika_kasr = true,
	replika_orlr = true,
	replika_shbr = true,
	replika_shbr_kitezh = true
}

function ITEM:CanEquipOutfit(client)
    local character = client:GetCharacter()
    if character and CLASSES[character.vars.class] then
        return true
    end

    client:NotifyLocalized("cannotEquipOutfit")
	return false
end
