
ITEM.name = "EULR Armor"
ITEM.description = "Light white-woven armor with vented seams matching the Elite Protektor design, featuring two red pauldrons per side and ceramic panels underneath."
ITEM.category = "Clothing"
ITEM.model = "models/armor/eulr_armor.mdl"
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
    if character and character.vars.class == "replika_eulr" then
        return true
    end

    client:NotifyLocalized("cannotEquipOutfit")
	return false
end
