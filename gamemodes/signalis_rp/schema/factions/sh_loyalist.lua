
FACTION.name = "Eusan Nation Loyalists"
FACTION.description = "What is left of the Eusan Nation. Loyalists hold Heimat and quarantine Leng, trying to restore order to a country that is falling apart."
FACTION.color = Color(176, 28, 34, 255)
FACTION.uiColor = Color(214, 44, 50) -- menus, has to be readable on black
FACTION.isDefault = false
FACTION.availableByDefault = false
FACTION.isGloballyRecognized = false

function FACTION:OnCharacterCreated(client, character)
	character:SetData("cid", Schema:ZeroNumber(math.random(1, 99999), 5))
end

FACTION_LOYALIST = FACTION.index
