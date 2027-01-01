
ITEM.name = "STCR Armor"
ITEM.description = "Armor clad in a high tensile polyethylene shell reinforced with bullet-resistant ceramic plating, with crimson straps across the top and middle and no shoulder pads."
ITEM.category = "Clothing"
ITEM.model = "models/eternalis/items/equipment/stcr_armor.mdl"
ITEM.outfitCategory = "body"

ITEM.bodyGroups = ix.class.GetArmorEquipped
ITEM.bodyGroupsUnequipped = ix.class.GetArmorUnequipped

ITEM.weight = 4

ITEM.width = 2
ITEM.height = 2

local CLASSES = {
	replika_stcr = true,
	replika_stcr_loyalist = true
}

function ITEM:CanEquipOutfit(client)
    local character = client:GetCharacter()
    if character and CLASSES[character.vars.class] then
        return true
    end

    client:NotifyLocalized("cannotEquipOutfit")
	return false
end
