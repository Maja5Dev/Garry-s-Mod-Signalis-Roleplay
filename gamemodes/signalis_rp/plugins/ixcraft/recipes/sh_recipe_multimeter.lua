
RECIPE.name = "Multimeter"
RECIPE.description = "Build a multimeter out of a control board."
RECIPE.model = "models/signalis_rp/multimeter.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["control_board"] = 1,
	["batteries"] = 1
}
RECIPE.results = {
	["multimeter"] = 1
}

RECIPE:PostHook("OnCanCraft", function(recipeTable, client)
	for _, v in pairs(ents.FindByClass("ix_station_assembly_bench")) do
		if (client:GetPos():DistToSqr(v:GetPos()) < 100 * 100) then
			return true
		end
	end

	return false, "You need to be near an assembly bench."
end)
