
FACTION.name = "Ash-Vultures"
FACTION.description = "The mobile fleet of Margravine Solis, drifting through the debris fields between Rotfront and Leng. They scavenge, smuggle, and sell to every side."
FACTION.color = Color(190, 120, 60, 255)
FACTION.uiColor = Color(196, 140, 86) -- menus, has to be readable on black
FACTION.isDefault = false
FACTION.availableByDefault = false
FACTION.isGloballyRecognized = false

function FACTION:OnCharacterCreated(client, character)
	character:SetData("cid", Schema:ZeroNumber(math.random(1, 99999), 5))
end

FACTION_VULTURE = FACTION.index
