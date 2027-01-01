
ITEM.name = "LSTR Armor"
ITEM.description = "White and sky blue segmented armor with streamlined flank vents, aerodynamic fins, and bullet-resistant ceramic plating beneath the surface and shoulder pads."
ITEM.category = "Clothing"
ITEM.model = "models/eternalis/items/equipment/lstr_armor.mdl"
ITEM.outfitCategory = "body"

ITEM.bodyGroups = ix.class.GetArmorEquipped
ITEM.bodyGroupsUnequipped = ix.class.GetArmorUnequipped

ITEM.weight = 4

ITEM.width = 2
ITEM.height = 2

local CLASSES = {
	replika_lstr = true,
	replika_lstr_alf = true
}

function ITEM:CanEquipOutfit(client)
    local character = client:GetCharacter()
    if character and CLASSES[character.vars.class] then
        return true
    end

    client:NotifyLocalized("cannotEquipOutfit")
	return false
end
