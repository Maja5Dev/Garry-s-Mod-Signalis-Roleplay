
RECIPE.name = "Door lock"
RECIPE.description = "Weld a heavy lock that can be put on a door."
RECIPE.model = "models/signalis_rp/door_lock.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["metal_plate"] = 2
}
RECIPE.results = {
	["door_lock"] = 1
}
RECIPE.tools = {
	"portable_welder"
}

RECIPE:PostHook("OnCanCraft", function(recipeTable, client)
	for _, v in pairs(ents.FindByClass("ix_station_assembly_bench")) do
		if (client:GetPos():DistToSqr(v:GetPos()) < 100 * 100) then
			return true
		end
	end

	return false, "You need to be near an assembly bench."
end)
