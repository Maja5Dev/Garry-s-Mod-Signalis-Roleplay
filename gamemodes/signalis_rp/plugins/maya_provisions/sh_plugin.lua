local PLUGIN = PLUGIN

PLUGIN.name = "Provisions"
PLUGIN.author = "Maya"
PLUGIN.description = "Hot meals, getting drunk and what other substances do to people."

-- The statuses themselves are in sh_config.lua of the advanced healing system.

ix.lang.AddTable("english", {
	mealHot = "It's still hot.",
	mealCold = "It has gone cold.",
	mealReheat = "Reheat",
	mealReheating = "Reheating...",
	mealAteHot = "A hot meal. You feel a little better.",
	provReasonDrunk = "The drink goes to your head",
	provReasonTooMuch = "You drank far too much",
	provReasonHangover = "You are sobering up",
	provReasonAddicted = "You drank too much lately",
	provReasonCraving = "You haven't had a drink in a while",
	provPassedOut = "Everything goes dark...",
	vendingSnacks = "Snack Machine",
	vendingDrinks = "Drink Machine",
	vendingMachineDesc = "Hums quietly. Takes ration marks.",
	vendingSoldOut = "Sold out."
})

ix.config.Add("mealHotTime", 10, "Minutes until a cooked meal goes cold, 0 means it always counts as cold", nil, {
	data = {min = 0, max = 120},
	category = "Provisions"
})
ix.config.Add("mealWarmth", 25, "How much warmth a hot meal gives back, needs the warmth system", nil, {
	data = {min = 0, max = 100},
	category = "Provisions"
})
ix.config.Add("alcoholEnabled", true, "Whether alcohol makes people drunk, needs the advanced healing system", nil, {
	category = "Provisions"
})
ix.config.Add("alcoholStrength", 1, "Multiplier for how strong alcohol is", nil, {
	data = {min = 0.1, max = 5, decimals = 1},
	category = "Provisions"
})
ix.config.Add("alcoholReplikaStrength", 0.5, "Multiplier for how strong alcohol is for Replikas", nil, {
	data = {min = 0, max = 5, decimals = 1},
	category = "Provisions"
})
ix.config.Add("alcoholSoberTime", 40, "Minutes it takes to get sober from as drunk as possible", nil, {
	data = {min = 1, max = 300},
	category = "Provisions"
})
ix.config.Add("alcoholHangoverTime", 30, "Minutes the worst hangover lasts", nil, {
	data = {min = 1, max = 300},
	category = "Provisions"
})
ix.config.Add("alcoholAddiction", true, "Whether alcohol is addictive", nil, {
	category = "Provisions"
})
ix.config.Add("alcoholCravingTime", 60, "Minutes without a drink until the withdrawal of an addicted person is at its worst", nil, {
	data = {min = 5, max = 300},
	category = "Provisions"
})
ix.config.Add("moonshineBadBatch", 15, "Percent chance that a batch of moonshine is poisonous", nil, {
	data = {min = 0, max = 100},
	category = "Provisions"
})
ix.config.Add("vendingRestockTime", 30, "Minutes until the snack and drink machines are full again, 0 means they never run out", nil, {
	data = {min = 0, max = 600},
	category = "Provisions"
})

ix.util.Include("sv_alcohol.lua")
ix.util.Include("sv_substances.lua")
