
RECIPE.name = "Noisemaker"
RECIPE.description = "Wire a relay and a battery into a loud little alarm."
RECIPE.model = "models/props_lab/reciever01d.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["circuit_board"] = 1,
	["relay"] = 1,
	["batteries"] = 1
}
RECIPE.results = {
	["noisemaker"] = 1
}

RECIPE:PostHook("OnCanCraft", function(recipeTable, client)
	for _, v in pairs(ents.FindByClass("ix_station_assembly_bench")) do
		if (client:GetPos():DistToSqr(v:GetPos()) < 100 * 100) then
			return true
		end
	end

	return false, "You need to be near an assembly bench."
end)
