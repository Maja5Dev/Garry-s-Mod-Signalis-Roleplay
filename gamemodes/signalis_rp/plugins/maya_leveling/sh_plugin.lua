local PLUGIN = PLUGIN

PLUGIN.name = "Levels and Leaderboard"
PLUGIN.author = "Maya"
PLUGIN.description = "Characters get experience for surviving and killing, and the tab menu ranks every character of the server."
PLUGIN.license = [[meow]]

-- what the leaderboard can be sorted by, clients send the index
PLUGIN.sorts = {"level", "survived", "kills", "playerKills", "npcKills"}

ix.lang.AddTable("english", {
	leaderboard = "Leaderboard",
	leaderboardRank = "#",
	leaderboardName = "Name",
	leaderboardSurvived = "Survived",
	leaderboardKills = "Kills",
	leaderboardPlayerKills = "Players",
	leaderboardNpcKills = "NPCs",
	leaderboardDead = "%s (dead)",
	leaderboardPage = "Page %d / %d",
	leaderboardOwnRank = "Your rank: %d",
	leaderboardPrevious = "Previous",
	leaderboardNext = "Next",
	level = "Level",
	levelProgress = "%d (%d / %d EXP)",
	levelUp = "You have reached level %d!",
	levelSet = "%s is now level %d.",
	levelGaveExperience = "%s got %d experience and is now level %d.",
	cmdCharSetLevel = "Set the level of a character.",
	cmdCharGiveExperience = "Give experience to a character."
})

ix.config.Add("levelsEnabled", false, "Whether characters get experience. Kills are counted either way.", nil, {
	category = "Levels"
})
ix.config.Add("leaderboardEnabled", false, "Whether to enable the leaderboard", nil, {
	category = "Levels"
})
ix.config.Add("levelBaseExperience", 100, "Experience from level 1 to 2. Every level after that needs this much more than the last one.", nil, {
	data = {min = 10, max = 10000},
	category = "Levels"
})
ix.config.Add("levelMax", 100, "The highest level.", nil, {
	data = {min = 1, max = 1000},
	category = "Levels"
})
ix.config.Add("levelSurvivalExperience", 2, "Experience for every minute of playing alive, not given to people who are AFK.", nil, {
	data = {min = 0, max = 1000},
	category = "Levels"
})
ix.config.Add("levelPlayerExperience", 50, "Experience for killing a player.", nil, {
	data = {min = 0, max = 10000},
	category = "Levels"
})
ix.config.Add("levelNpcExperience", 10, "Experience for killing an NPC with 100 health, tougher ones give up to 5 times as much.", nil, {
	data = {min = 0, max = 10000},
	category = "Levels"
})
ix.config.Add("levelRepeatTime", 10, "Minutes until killing the same character gives experience again.", nil, {
	data = {min = 0, max = 1440},
	category = "Levels"
})
ix.config.Add("leaderboardHideStrangers", false, "Whether the leaderboard hides the names of characters that you don't recognize.", nil, {
	category = "Levels"
})

-- the level isn't saved, it always comes from the experience
ix.char.RegisterVar("experience", {
	field = "experience",
	fieldType = ix.type.number,
	default = 0,
	isLocal = true,
	bNoDisplay = true
})

ix.char.RegisterVar("playerKills", {
	field = "player_kills",
	fieldType = ix.type.number,
	default = 0,
	isLocal = true,
	bNoDisplay = true
})

ix.char.RegisterVar("npcKills", {
	field = "npc_kills",
	fieldType = ix.type.number,
	default = 0,
	isLocal = true,
	bNoDisplay = true
})

-- when they died permanently, 0 while they can still be played
ix.char.RegisterVar("deathTime", {
	field = "death_time",
	fieldType = ix.type.number,
	default = 0,
	bNoNetworking = true,
	bNoDisplay = true
})

-- all the experience it takes to get to a level
function PLUGIN:GetLevelExperience(level)
	return ix.config.Get("levelBaseExperience", 100) * level * (level - 1) / 2
end

function PLUGIN:GetLevelFromExperience(experience)
	local level = math.floor((1 + math.sqrt(1 + 8 * experience / ix.config.Get("levelBaseExperience", 100))) / 2)

	return math.Clamp(level, 1, ix.config.Get("levelMax", 100))
end

function PLUGIN:GetLevel(character)
	return self:GetLevelFromExperience(character:GetExperience())
end

ix.command.Add("CharSetLevel", {
	description = "@cmdCharSetLevel",
	adminOnly = true,
	arguments = {ix.type.character, ix.type.number},
	OnRun = function(self, client, target, level)
		level = math.Clamp(math.floor(level), 1, ix.config.Get("levelMax", 100))
		target:SetExperience(PLUGIN:GetLevelExperience(level))

		return "@levelSet", target:GetName(), level
	end
})

ix.command.Add("CharGiveExperience", {
	description = "@cmdCharGiveExperience",
	adminOnly = true,
	arguments = {ix.type.character, ix.type.number},
	OnRun = function(self, client, target, amount)
		amount = math.Clamp(math.floor(amount), 1, 1000000)
		PLUGIN:GiveExperience(target, amount)

		return "@levelGaveExperience", target:GetName(), amount, PLUGIN:GetLevel(target)
	end
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
