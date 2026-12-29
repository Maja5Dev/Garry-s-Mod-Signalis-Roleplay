
RECIPE.name = "Control board"
RECIPE.description = "Fit a bare circuit board with a relay and wiring."
RECIPE.model = "models/signalis_rp/circuit_board_populated.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["circuit_board"] = 1,
	["relay"] = 1,
	["wire_reel"] = 1
}
RECIPE.results = {
	["control_board"] = 1
}
RECIPE.tools = {
	"multimeter"
}

RECIPE:PostHook("OnCanCraft", function(recipeTable, client)
	for _, v in pairs(ents.FindByClass("ix_station_assembly_bench")) do
		if (client:GetPos():DistToSqr(v:GetPos()) < 100 * 100) then
			return true
		end
	end

	return false, "You need to be near an assembly bench."
end)
