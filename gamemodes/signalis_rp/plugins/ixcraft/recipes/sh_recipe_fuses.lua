
RECIPE.name = "Fuses"
RECIPE.description = "Stamp and wire a few high-voltage fuses."
RECIPE.model = "models/eternalis/items/technical/fuse.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["metal_plate"] = 1,
	["wire_reel"] = 1
}
RECIPE.results = {
	["fuse"] = 3
}

RECIPE:PostHook("OnCanCraft", function(recipeTable, client)
	for _, v in pairs(ents.FindByClass("ix_station_stamping_press")) do
		if (client:GetPos():DistToSqr(v:GetPos()) < 100 * 100) then
			return true
		end
	end

	return false, "You need to be near a stamping press."
end)
