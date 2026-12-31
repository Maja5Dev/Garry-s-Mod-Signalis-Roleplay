
FACTION.name = "Kitezh Navy"
FACTION.description = "The naval junta of Lord-Admiral Vance on Kitezh. Anyone who shows corruption, bioresonance or psychic sensitivity is executed."
FACTION.color = Color(48, 88, 150, 255)
FACTION.uiColor = Color(78, 128, 206) -- menus, has to be readable on black
FACTION.isDefault = false
FACTION.availableByDefault = false
FACTION.isGloballyRecognized = false

function FACTION:OnCharacterCreated(client, character)
	character:SetData("cid", Schema:ZeroNumber(math.random(1, 99999), 5))
end

FACTION_KITEZH = FACTION.index
