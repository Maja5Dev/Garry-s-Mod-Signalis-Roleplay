
RECIPE.name = "Air filter"
RECIPE.description = "Pack fabric and crushed coal into a metal frame."
RECIPE.model = "models/signalis_rp/gasmix.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["fabric"] = 1,
	["coal"] = 1,
	["metal_plate"] = 1
}
RECIPE.results = {
	["air_filter"] = 2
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
