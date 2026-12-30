FACTION.name = "Seeker Collective"
FACTION.description = "Remnants of an old army unit."
FACTION.color = Color(127, 0, 255)
FACTION.models = {"models/maya/choir_cultist_m.mdl"}
FACTION.isDefault = false
FACTION.availableByDefault = false
FACTION.isGloballyRecognized = false

function FACTION:OnCharacterCreated(client, character)
	character:SetData("cid", Schema:ZeroNumber(math.random(1, 99999), 5))
end

FACTION_SEEKER = FACTION.index
