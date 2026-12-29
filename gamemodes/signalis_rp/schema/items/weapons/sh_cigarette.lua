ITEM.name = "Cigarette"
ITEM.description = [[A singular cigarette.]]

ITEM.model = "models/eternalis/items/goods/cigarette.mdl"
ITEM.class = "kanade_cigar"

ITEM.weaponCategory = "melee"

ITEM.width = 1
ITEM.height = 1

ITEM.weight = 0.1

-- burning down and addiction are in the smoking plugin
function ITEM:GetDescription()
	local smoking = ix.plugin.Get("maya_smoking")
	local drags = smoking and smoking:GetDragsLeft(self)

	return drags and self.description .. "\n" .. "Drags left: " .. math.ceil(drags) or self.description
end
