
RECIPE.name = "Metal plate"
RECIPE.description = "Press empty cans into a metal plate."
RECIPE.model = "models/signalis_rp/metal_plate.mdl"
RECIPE.category = "Technical"
RECIPE.requirements = {
	["metal_can"] = 4
}
RECIPE.results = {
	["metal_plate"] = 1
}

RECIPE:PostHook("OnCanCraft", function(recipeTable, client)
	for _, v in pairs(ents.FindByClass("ix_station_stamping_press")) do
		if (client:GetPos():DistToSqr(v:GetPos()) < 100 * 100) then
			return true
		end
	end

	return false, "You need to be near a stamping press."
end)
