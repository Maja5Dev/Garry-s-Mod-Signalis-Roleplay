
RECIPE.name = "EPIC Sandwich"
RECIPE.description = "Craft a sandwich."
RECIPE.model = "models/foodnhouseholditems/sandwich.mdl"
RECIPE.requirements = {
	["tomato"] = 1,
	["lettuce"] = 1,
	["cheese_slice"] = 1,
	["bread_slice"] = 2
}
RECIPE.results = {
	["sandwich"] = 1,
}
RECIPE.tools = {
	"kitchen_knife"
}
RECIPE.flag = "ammo_station"

RECIPE:PostHook("OnCanCraft", function(recipeTable, client)
	for _, v in pairs(ents.FindByClass("ix_station_reload_station")) do
		if (client:GetPos():DistToSqr(v:GetPos()) < 100 * 100) then
			return true
		end
	end

	return false, "You need to be near a reload station."
end)
