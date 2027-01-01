local PLUGIN = PLUGIN

PLUGIN.name = "Hygiene"
PLUGIN.author = "Maya"
PLUGIN.description = "Everyone slowly gets dirty until they take a shower. It shows on their model and tires them out faster."
PLUGIN.license = [[meow]]

-- the dirt, from 0 to 100, that each look starts at
PLUGIN.looks = {50, 85}

ix.lang.AddTable("english", {
	hygieneLook1 = "They look dirty.",
	hygieneLook2 = "They are filthy, and you can smell it.",
	hygieneGotDirty = "You feel dirty. A shower would do you good.",
	hygieneGotFilthy = "You are filthy. You really need a shower.",
	hygieneClean = "You are clean again.",
	hygieneReason = "You haven't showered in a long time",
	cmdCharSetDirt = "Set how dirty a character is, from 0 to 100.",
	hygieneSet = "%s is now %s%% dirty."
})

ix.config.Add("hygieneEnabled", true, "Whether characters get dirty and have to shower.", nil, {
	category = "Hygiene"
})
ix.config.Add("hygieneTime", 150, "Minutes of playing until someone who never showers is as dirty as it gets. They start to look dirty after half of it.", nil, {
	data = {min = 5, max = 1440},
	category = "Hygiene"
})
ix.config.Add("hygieneShowerTime", 15, "Seconds under a shower until even the dirtiest are clean.", nil, {
	data = {min = 1, max = 120},
	category = "Hygiene"
})
ix.config.Add("hygieneNeedsShower", true, "Whether nobody gets dirty on maps where no shower was placed.", nil, {
	category = "Hygiene"
})

-- 0 is clean, 1 is dirty, 2 is filthy
function PLUGIN:GetLook(client)
	return ix.config.Get("hygieneEnabled", true) and client:GetNetVar("dirt", 0) or 0
end

ix.command.Add("CharSetDirt", {
	description = "@cmdCharSetDirt",
	adminOnly = true,
	arguments = {ix.type.character, ix.type.number},
	OnRun = function(self, client, target, dirt)
		dirt = math.Clamp(math.Round(dirt), 0, 100)
		PLUGIN:SetDirt(target:GetPlayer(), dirt)

		return "@hygieneSet", target:GetName(), dirt
	end
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
