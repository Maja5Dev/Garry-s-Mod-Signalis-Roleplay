
RECIPE.name = "Schwarzgebrannter (potatoes)"
RECIPE.description = "Distill 2 bottles of spirit out of potatoes. A batch can go wrong without anyone noticing."
RECIPE.model = "models/the right mix/trm_vodka.mdl"
RECIPE.category = "Substances"
RECIPE.station = "chemistry_table"
RECIPE.requirements = {
	["potato"] = 6,
	["water"] = 2
}
RECIPE.results = {

}
RECIPE.tools = {
	"cooking_pot"
}

RECIPE.bottles = 2

-- the bottles are added here because a bad batch is saved on them
RECIPE:PostHook("OnCraft", function(recipeTable, client)
	local inventory = client:GetCharacter():GetInventory()
	local data = math.random(100) <= ix.config.Get("moonshineBadBatch", 15) and {bad = true} or nil

	for _ = 1, recipeTable.bottles do
		if (!inventory:Add("moonshine", 1, data)) then
			ix.item.Spawn("moonshine", client, nil, nil, data)
		end
	end
end)
