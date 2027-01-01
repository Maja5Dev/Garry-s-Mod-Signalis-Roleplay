local PLUGIN = PLUGIN

PLUGIN.name = "Profile Cards"
PLUGIN.author = "Maya"
PLUGIN.description = "The red file from the game, for meeting someone new and for reading ID cards."

ix.lang.AddTable("english", {
	profileNumber = "PKZ: %s",
	profileType = "Typus: %s",
	profileGranted = "AKTENZUGRIFF GESTATTET",
	profileMissing = "KEINE AKTE GEFUNDEN",
	profileNoPicture = "KEIN BILD",
	profileGestalt = "GESTALT",
	profileReplika = "REPLIKA",

	profileRead = "Read File",
	profileShow = "Show to Person",
	profileShown = "You show your card.",
	profileNobody = "You have to look at someone close to you.",

	optProfileCardsEnabled = "Show profile cards",
	optdProfileCardsEnabled = "Shows the file of everyone you meet for the first time. Cards that you read yourself are always shown."
})

ix.config.Add("profileCardsEnabled", true, "Whether the file of someone is shown when meeting them for the first time.", nil, {
	category = "Profile Cards"
})

PLUGIN.meetDistance = 160
PLUGIN.showDistance = 128

-- ID cards from Helix's item menu, in the inventory and on the floor
local function AddCardFunctions(item)
	item.functions.ReadFile = {
		name = "profileRead",
		icon = "icon16/vcard.png",
		OnRun = function(itemTable)
			PLUGIN:SendCard(itemTable.player, itemTable)
			return false
		end
	}

	item.functions.ShowCard = {
		name = "profileShow",
		icon = "icon16/user_go.png",
		OnRun = function(itemTable)
			PLUGIN:ShowCard(itemTable.player, itemTable)
			return false
		end,
		OnCanRun = function(itemTable)
			return !IsValid(itemTable.entity)
		end
	}
end

-- Other plugins add items too, they all exist one tick later
function PLUGIN:InitializedPlugins()
	timer.Simple(0, function()
		for _, item in pairs(ix.item.list) do
			if (item.base == "base_id_cards") then
				AddCardFunctions(item)
			end
		end
	end)
end

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
