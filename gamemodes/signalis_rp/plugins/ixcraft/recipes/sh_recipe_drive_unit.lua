
RECIPE.name = "Drive unit"
RECIPE.description = "Build a data drive with its own motor."
RECIPE.model = "models/signalis_rp/drive.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["control_board"] = 1,
	["electric_motor"] = 1,
	["metal_plate"] = 1
}
RECIPE.results = {
	["drive_unit"] = 1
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
