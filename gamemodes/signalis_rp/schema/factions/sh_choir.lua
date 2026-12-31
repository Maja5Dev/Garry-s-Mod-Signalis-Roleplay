
FACTION.name = "Harmonic Choir"
FACTION.description = "A cult of former imperial bioresonance researchers and their followers. They want to become one with the Signal, and let it engulf the whole world."
FACTION.color = Color(140, 26, 58, 255)
FACTION.uiColor = Color(200, 50, 100) -- menus, has to be readable on black
FACTION.isDefault = false
FACTION.availableByDefault = false
FACTION.isGloballyRecognized = false

function FACTION:OnCharacterCreated(client, character)
	character:SetData("cid", Schema:ZeroNumber(math.random(1, 99999), 5))
end

FACTION_CHOIR = FACTION.index
