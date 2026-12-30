
ITEM.name = "STCR Armor"
ITEM.description = "Armor clad in a high tensile polyethylene shell reinforced with bullet-resistant ceramic plating, with crimson straps across the top and middle and no shoulder pads."
ITEM.category = "Clothing"
ITEM.model = "models/eternalis/items/equipment/stcr_armor.mdl"
ITEM.outfitCategory = "body"

ITEM.bodyGroups = {
	["armor"] = 1
}
ITEM.bodyGroupsUnequipped = {
	["armor"] = 0
}

ITEM.weight = 4

ITEM.width = 2
ITEM.height = 2

function ITEM:CanEquipOutfit(client)
    local character = client:GetCharacter()
    if character and character.vars.class == "replika_stcr" then
        return true
    end

    client:NotifyLocalized("cannotEquipOutfit")
	return false
end
