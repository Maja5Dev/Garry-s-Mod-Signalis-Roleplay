
RECIPE.name = "Water filter"
RECIPE.description = "Seal crushed coal into a filter canister."
RECIPE.model = "models/signalis_rp/eten_can.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["sealing_rings"] = 1,
	["coal"] = 1,
	["metal_plate"] = 1
}
RECIPE.results = {
	["water_filter"] = 2
}
RECIPE.tools = {
	"angle_grinder"
}

RECIPE:PostHook("OnCanCraft", function(recipeTable, client)
	for _, v in pairs(ents.FindByClass("ix_station_assembly_bench")) do
		if (client:GetPos():DistToSqr(v:GetPos()) < 100 * 100) then
			return true
		end
	end

	return false, "You need to be near an assembly bench."
end)
