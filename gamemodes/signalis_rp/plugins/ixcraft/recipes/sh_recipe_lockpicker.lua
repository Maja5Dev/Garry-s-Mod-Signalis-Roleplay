
RECIPE.name = "Ultrauge SL-4"
RECIPE.description = "Build an electronic lockpick for door locks."
RECIPE.model = "models/props_lab/reciever01d.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["control_board"] = 1,
	["batteries"] = 1,
	["metal_plate"] = 1
}
RECIPE.results = {
	["lockpicker"] = 1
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
