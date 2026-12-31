local PLUGIN = PLUGIN

PLUGIN.name = "Corruption"
PLUGIN.author = "Maya"
PLUGIN.description = "Replikas can be corrupted by bioresonance, long range radio and other corrupted. It shows on their body, and the lost ones change completely."
PLUGIN.license = [[meow]]

-- The level goes from 0 to 100. It's a progressive health status of the advanced healing system, so nothing in here happens while
-- that one is off.
PLUGIN.STATUS = "corruption"

-- the level each stage starts at. 1: they notice it, 2: others can see it and it doesn't go away on its own anymore,
-- 3: their speech breaks up and they're contagious, 4: lost
PLUGIN.stages = {25, 50, 75, 100}
PLUGIN.VISIBLE = 2
PLUGIN.CONTAGIOUS = 3
PLUGIN.LOST = 4

-- The Maya models with a version for the lost in models/maya/corrupted, from signalis_content_playermodels.
-- Everyone else keeps their model and only gets the torn shell drawn over it, as far as their materials have one.
PLUGIN.models = {}

for _, name in ipairs({
	"lstr", "eulr", "arar", "klbr", "adlr", "star", "stcr", "kncr", "fklr", "sptr", "abtr", "sglr", "tubr", "wrnr", "alkr",
	"habr", "orlr", "mnhr", "swnr"
}) do
	PLUGIN.models["models/maya/" .. name .. ".mdl"] = "models/maya/corrupted/" .. name .. ".mdl"
end

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")

ix.config.Add("corruptionEnabled", true, "Whether Replikas can be corrupted", nil, {
	category = "Corruption"
})
ix.config.Add("corruptionMultiplier", 1, "How fast corruption grows, from everything that causes it", nil, {
	data = {min = 0, max = 10, decimals = 1},
	category = "Corruption"
})
ix.config.Add("corruptionRecovery", 0.5, "Percent of corruption that fades per minute below 50%, while nothing causes it", nil, {
	data = {min = 0, max = 10, decimals = 1},
	category = "Corruption"
})
ix.config.Add("corruptionCreep", 0.3, "Percent of corruption that grows on its own per minute from 50% on", nil, {
	data = {min = 0, max = 10, decimals = 1},
	category = "Corruption"
})
ix.config.Add("corruptionContact", 1, "Percent of corruption per minute from being close to someone badly corrupted. Corrupted NPCs give half of it", nil, {
	data = {min = 0, max = 20, decimals = 1},
	category = "Corruption"
})
ix.config.Add("corruptionHit", 4, "Percent of corruption from being hit by corrupted NPCs, or by the fists of the lost", nil, {
	data = {min = 0, max = 50, decimals = 1},
	category = "Corruption"
})
ix.config.Add("corruptionRadio", 1.5, "Percent of corruption from every message sent over a long range radio. Everyone who receives it gets half. Gestalts get bioresonant sickness instead", nil, {
	data = {min = 0, max = 20, decimals = 1},
	category = "Corruption"
})
ix.config.Add("corruptionCalibration", 20, "Percent of corruption a calibration pod takes away. The lost need a neural dampener in their system for it", nil, {
	data = {min = 0, max = 100},
	category = "Corruption"
})
ix.config.Add("corruptionDampener", 15, "Percent of corruption a neural dampener takes away", nil, {
	data = {min = 0, max = 100},
	category = "Corruption"
})
ix.config.Add("corruptionDampenerTime", 10, "Minutes a neural dampener keeps corruption from growing", nil, {
	data = {min = 0, max = 120},
	category = "Corruption"
})
ix.config.Add("corruptionDeath", 50, "Percent of corruption that is gone after dying", nil, {
	data = {min = 0, max = 100},
	category = "Corruption"
})
ix.config.Add("corruptionPunch", 1.75, "Multiplies the damage of the fists of the lost", nil, {
	data = {min = 1, max = 5, decimals = 2},
	category = "Corruption"
})
ix.config.Add("corruptionModels", true, "Whether the lost get another model", nil, {
	category = "Corruption"
})
ix.config.Add("corruptionSpeech", true, "Whether the speech of the badly corrupted breaks up for everyone who isn't bioresonant or corrupted too", nil, {
	category = "Corruption"
})
ix.config.Add("corruptionFriendlyNPCs", true, "Whether corrupted NPCs leave the lost alone", nil, {
	category = "Corruption"
})

-- set in /AreaEdit, percent of corruption per minute while inside of the area
function PLUGIN:SetupAreaProperties()
	ix.area.AddProperty("corruption", ix.type.number, 0)
end

-- the animation classes of the schema aren't there yet when this file runs
function PLUGIN:InitializedPlugins()
	for model, lost in pairs(self.models) do
		ix.anim.SetModelClass(lost, ix.anim.GetModelClass(model))
	end
end

function PLUGIN:GetStage(level)
	local stage = 0

	for i, start in ipairs(self.stages) do
		if (level >= start) then
			stage = i
		end
	end

	return stage
end

local plymeta = FindMetaTable("Player")

-- 0 until others can see it, only the server knows about it before that
function plymeta:GetVisibleCorruption()
	return self:GetNetVar("corruption", 0)
end

function plymeta:IsLost()
	return self:GetVisibleCorruption() >= PLUGIN.LOST
end

ix.command.Add("CharSetCorruption", {
	description = "@cmdCharSetCorruption",
	adminOnly = true,
	arguments = {ix.type.character, ix.type.number},
	OnRun = function(self, client, character, amount)
		local target = character:GetPlayer()

		if (!IsValid(target)) then
			return "@plyNoExist"
		end

		if (!PLUGIN:CanCorrupt(target)) then
			return "@corruptionCant", character:GetName()
		end

		target:SetCorruption(amount)
		ix.log.Add(client, "corruptionSet", character:GetName(), math.Round(target:GetCorruption()))

		return "@corruptionSet", character:GetName(), math.Round(target:GetCorruption())
	end
})
