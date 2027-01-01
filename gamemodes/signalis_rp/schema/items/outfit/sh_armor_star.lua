
ITEM.name = "STAR Armor"
ITEM.description = "Armor clad in high tensile polyethylene and reinforced with bullet-resistant ceramic plating, a matte black segmented cuirass over extended leg plating."
ITEM.category = "Clothing"
ITEM.model = "models/eternalis/items/equipment/star_armor.mdl"
ITEM.outfitCategory = "body"

ITEM.bodyGroups = ix.class.GetArmorEquipped
ITEM.bodyGroupsUnequipped = ix.class.GetArmorUnequipped

ITEM.weight = 4

ITEM.width = 2
ITEM.height = 2

local CLASSES = {
	replika_star = true,
	replika_star_choir = true,
	replika_star_loyalist = true,
	replika_nsbr = true
}

function ITEM:CanEquipOutfit(client)
    local character = client:GetCharacter()
    if character and CLASSES[character.vars.class] then
        return true
    end

    client:NotifyLocalized("cannotEquipOutfit")
	return false
end
