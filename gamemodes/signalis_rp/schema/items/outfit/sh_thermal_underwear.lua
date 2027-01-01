
ITEM.name = "Thermal Underwear"
ITEM.description = "A padded shirt and trousers that go under any uniform or armor. Without a proper coat, nobody should go out on the surface without them."
ITEM.category = "Clothing"
ITEM.model = "models/signalis_rp/fabric.mdl"
ITEM.outfitCategory = "underwear" -- has no slot, so it doesn't take the one for armor. How warm it is: plugins/warmth/sv_clothes.lua

-- can't be seen, and without these the outfit base would reset all other clothes
ITEM.bodyGroups = {}
ITEM.bodyGroupsUnequipped = {}

ITEM.weight = 1

ITEM.width = 2
ITEM.height = 1
