
FACTION.name = "Ivory Court"
FACTION.description = "The Legitimists of Grand Duke Vane-Kestrel on Vineta, a direct descendant of the Empress. To them bioresonance is a gift that has to be preserved in its pure form."
FACTION.color = Color(122, 92, 190, 255)
FACTION.uiColor = Color(146, 116, 214) -- menus, has to be readable on black
FACTION.isDefault = false
FACTION.availableByDefault = false
FACTION.isGloballyRecognized = false

function FACTION:OnCharacterCreated(client, character)
	character:SetData("cid", Schema:ZeroNumber(math.random(1, 99999), 5))
end

FACTION_COURT = FACTION.index
