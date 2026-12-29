local PLUGIN = PLUGIN

PLUGIN.name = "Smoking"
PLUGIN.author = "Maya"
PLUGIN.description = "Cigarettes burn down, calm the nerves and are addictive."

ix.lang.AddTable("english", {
	smokingBurned = "Your cigarette has burned down.",
	smokingReasonAddicted = "You smoked too much lately",
	smokingReasonCraving = "You haven't smoked in a while"
})

ix.config.Add("smokingDrags", 10, "How many full drags a cigarette lasts for, 0 means they never burn down", nil, {
	data = {min = 0, max = 50},
	category = "Smoking"
})
ix.config.Add("smokingAddiction", true, "Whether smoking is addictive, needs the advanced healing system", nil, {
	category = "Smoking"
})
ix.config.Add("smokingAddictionSpeed", 1, "Multiplier for how fast people get addicted, at 1 it takes about 6 cigarettes in a short time", nil, {
	data = {min = 0.1, max = 10, decimals = 1},
	category = "Smoking"
})
ix.config.Add("smokingCravingTime", 40, "Minutes without a cigarette until the withdrawal of an addicted person is at its worst", nil, {
	data = {min = 5, max = 300},
	category = "Smoking"
})

-- how much of a cigarette is left, nil when they last forever
function PLUGIN:GetDragsLeft(item)
	local drags = ix.config.Get("smokingDrags", 10)
	if drags <= 0 then return end

	return math.max(drags - item:GetData("burned", 0), 0)
end

ix.util.Include("sv_plugin.lua")
