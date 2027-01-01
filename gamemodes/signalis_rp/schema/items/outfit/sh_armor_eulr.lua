
ITEM.name = "EULR Armor"
ITEM.description = "Light white-woven armor with vented seams matching the Elite Protektor design, featuring two red pauldrons per side and ceramic panels underneath."
ITEM.category = "Clothing"
ITEM.model = "models/armor/eulr_armor.mdl"
ITEM.outfitCategory = "body"

ITEM.bodyGroups = ix.class.GetArmorEquipped
ITEM.bodyGroupsUnequipped = ix.class.GetArmorUnequipped

ITEM.weight = 4

ITEM.width = 2
ITEM.height = 2

local CLASSES = {
	replika_eulr = true,
	replika_eulr_imperial = true
}

function ITEM:CanEquipOutfit(client)
    local character = client:GetCharacter()
    if character and CLASSES[character.vars.class] then
        return true
    end

    client:NotifyLocalized("cannotEquipOutfit")
	return false
end
