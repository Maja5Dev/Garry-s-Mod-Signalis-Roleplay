
ITEM.name = "Diskette Base"
ITEM.model = Model("models/eternalis/items/technical/diskette.mdl") -- skins: 0 red, 1 blue
ITEM.description = "A magneto-optical data storage diskette for use in office computers."
ITEM.category = "Diskettes"
ITEM.skin = 0
ITEM.width = 1
ITEM.height = 1
ITEM.weight = 0.1
ITEM.interactSounds = {take = "lift", drop = "put"}

-- What a terminal runs while this diskette is inside, see the programs folder of the terminals plugin.
ITEM.program = "data"

function ITEM:GetDescription()
	local title = self:GetData("title", "")

	if (title != "") then
		return self.description .. "\nThe label reads \"" .. title .. "\"."
	end

	return self.description
end
