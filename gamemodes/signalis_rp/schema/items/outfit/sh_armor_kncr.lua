
ITEM.name = "KNCR Armor"
ITEM.description = "Bullet-Resistant Armor Plating for Kranich units."
ITEM.category = "Clothing"
ITEM.model = "models/eternalis/items/equipment/stcr_armor.mdl"
ITEM.outfitCategory = "body"
ITEM.mayaGroups = {["Armor"] = 1}

ITEM.bodyGroups = {
	["armor"] = 0
}
ITEM.bodyGroupsUnequipped = {
	["armor"] = 1
}

ITEM.weight = 4

ITEM.width = 2
ITEM.height = 2

function ITEM:CanEquipOutfit(client)
    local character = client:GetCharacter()
    if character and (character.vars.class == "replika_kncr" or character.vars.class == "replika_habr") then
        return true
    end

    client:NotifyLocalized("cannotEquipOutfit")
	return false
end
