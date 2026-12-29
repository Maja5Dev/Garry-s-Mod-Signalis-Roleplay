
ITEM.name = "Tweezers"
ITEM.model = Model("models/props_c17/tools_pliers01a.mdl")
ITEM.description = "Fine steel tweezers. Pulls out a bullet that is still stuck in a wound."
ITEM.skin = 0

ITEM.weight = 0.1

ITEM.category = "Medical"
ITEM.price = 25
ITEM.addHealth = 0
ITEM.applySound = "physics/flesh/flesh_squishy_impact_hard1.wav"

-- no use without a bullet to pull out
ITEM.onlyTreats = true

-- not used up, they only wear down
function ITEM:UseUp()
	if ix.condition then
		ix.condition.WearTool(self)
	end
end
