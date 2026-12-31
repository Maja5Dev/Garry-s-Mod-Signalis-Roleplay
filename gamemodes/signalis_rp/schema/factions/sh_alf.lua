
FACTION.name = "Anarchist Liberation Front"
FACTION.description = "Guerilla fighters from the tunnels of Rotfront and the asteroid belt. They want to abolish both the surveillance state of the Nation and the regime of the Empire, and want nothing to do with bioresonance."
FACTION.color = Color(214, 110, 34, 255)
FACTION.uiColor = Color(222, 120, 34) -- menus, has to be readable on black
FACTION.isDefault = false
FACTION.availableByDefault = false
FACTION.isGloballyRecognized = false

function FACTION:OnCharacterCreated(client, character)
	character:SetData("cid", Schema:ZeroNumber(math.random(1, 99999), 5))
end

FACTION_ALF = FACTION.index
