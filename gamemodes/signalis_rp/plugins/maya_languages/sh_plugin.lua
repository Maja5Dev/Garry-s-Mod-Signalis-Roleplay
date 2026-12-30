local PLUGIN = PLUGIN

PLUGIN.name = "Languages"
PLUGIN.author = "Maya"
PLUGIN.description = "Characters speak languages with a fluency from 0 to 100, and only hear what they understand."
PLUGIN.license = [[meow]]

-- Characters with this flag speak and understand every language.
PLUGIN.POLYGLOT_FLAG = "P"

-- The plain chat types that are spoken in the character's language, and the language chat type each one becomes.
-- range is a multiplier of chatRange, the same ones the plain chat types use. command is the one-off command, e.g. /LW.
PLUGIN.modes = {
	ic = {chatType = "lang_ic", range = 1, key = "Say", command = "L", indicator = "chatTalking"},
	w = {chatType = "lang_w", range = 0.25, key = "Whisper", command = "LW", indicator = "chatWhispering"},
	y = {chatType = "lang_y", range = 2, key = "Yell", command = "LY", indicator = "chatYelling"},
	scream = {chatType = "lang_scream", range = 4, key = "Scream", command = "LS", indicator = "chatYelling"}
}

-- The other way around, which plain chat type a language chat type belongs to. Used by the chathead plugin.
PLUGIN.chatModes = {}

for mode, info in pairs(PLUGIN.modes) do
	PLUGIN.chatModes[info.chatType] = mode
end

CAMI.RegisterPrivilege({
	Name = "Manage Languages",
	MinAccess = "admin"
})

-- Lowest fluency for each label, highest first. 0 means the character only recognizes the language.
PLUGIN.fluencyLevels = {
	{100, "languageLevelNative"},
	{80, "languageLevelFluent"},
	{60, "languageLevelProficient"},
	{40, "languageLevelConversational"},
	{20, "languageLevelBasic"},
	{1, "languageLevelBeginner"},
	{0, "languageLevelRecognized"}
}

-- Every language that currently exists. Minor ones are only in here while the languageMinorEnabled config is on.
PLUGIN.languages = {}
PLUGIN.minorLanguages = {}
PLUGIN.categories = {}

ix.lang.AddTable("english", {
	languages = "Languages",

	cmdSpeakLanguage = "Choose the language your character speaks in.",
	cmdLanguageSay = "Say something in a language. Use the language's name or ID.",
	cmdLanguageWhisper = "Whisper something in a language.",
	cmdLanguageYell = "Yell something in a language.",
	cmdLanguageScream = "Scream something in a language.",
	cmdCharSetLanguage = "Set how well a character knows a language, from 0 (only recognizes it) to 100.",
	cmdCharRemoveLanguage = "Make a character forget a language.",
	cmdCharLanguages = "List the languages a character knows.",
	cmdLanguageMenu = "Edit the languages of a player.",

	languageNotFound = "There is no language called '%s'.",
	languageCantSpeak = "You do not know %s well enough to speak it.",
	languageSpeaking = "You are now speaking %s.",
	languageSet = "%s now knows %s (%d%%).",
	languageRemoved = "%s no longer knows %s.",
	languageNotKnown = "%s does not know %s.",
	languageNoneKnown = "%s does not know any languages.",
	languageListed = "%s knows: %s.",
	languageMenuSaved = "You have updated the languages of %s.",
	languageMenuTitle = "Languages of %s",
	languageMenuKnown = "Known",
	languageMenuSave = "Save",
	languageMenuSearch = "Search...",
	languageHelpInfo = "Click a language you know to speak in it. You are speaking: %s",
	languageHelpNone = "nothing",
	languageHelpPolyglot = "You know every language.",
	languageUnknown = "Unknown",

	languageLevelNative = "Native",
	languageLevelFluent = "Fluent",
	languageLevelProficient = "Proficient",
	languageLevelConversational = "Conversational",
	languageLevelBasic = "Basic",
	languageLevelBeginner = "Beginner",
	languageLevelRecognized = "Recognized",

	-- language + Sign? + mode + understanding. The understood lines get the name, the language and the text.
	languageSay = "%s says in %s \"%s\"",
	languageWhisper = "%s whispers in %s \"%s\"",
	languageYell = "%s yells in %s \"%s\"",
	languageScream = "%s screams in %s \"%s\"",
	languageSignSay = "%s signs in %s \"%s\"",
	languageSignWhisper = "%s subtly signs in %s \"%s\"",
	languageSignYell = "%s broadly signs in %s \"%s\"",
	languageSignScream = "%s frantically signs in %s \"%s\"",
	languageSaySomething = "%s says something in %s.",
	languageWhisperSomething = "%s whispers something in %s.",
	languageYellSomething = "%s yells something in %s.",
	languageScreamSomething = "%s screams something in %s.",
	languageSignSaySomething = "%s signs something in %s.",
	languageSignWhisperSomething = "%s subtly signs something in %s.",
	languageSignYellSomething = "%s broadly signs something in %s.",
	languageSignScreamSomething = "%s frantically signs something in %s.",
	languageSayUnknown = "%s speaks in a language you do not understand.",
	languageWhisperUnknown = "%s whispers in a language you do not understand.",
	languageYellUnknown = "%s yells in a language you do not understand.",
	languageScreamUnknown = "%s screams in a language you do not understand.",
	languageSignSayUnknown = "%s gestures something with their hands.",
	languageSignWhisperUnknown = "%s discreetly gestures something with their hands.",
	languageSignYellUnknown = "%s broadly gestures something with their hands.",
	languageSignScreamUnknown = "%s wildly gestures something with their hands."
})

ix.config.Add("languageDefault", "eusan", "The language ID characters are given at full fluency if they know no languages. Leave empty to give none.", nil, {
	category = "Languages"
})

ix.config.Add("languageSignRange", 0.5, "How far sign languages can be seen, as a multiplier of the normal hearing range.", nil, {
	data = {min = 0.1, max = 2, decimals = 2},
	category = "Languages"
})

ix.config.Add("languageMinorEnabled", false, "Whether the smaller old Earth languages exist, the biggest ones always do. While off nobody can see, speak or be given them.",
	function(oldValue, newValue)
		PLUGIN:SetMinorEnabled(newValue)
	end, {
	category = "Languages"
})

ix.flag.Add(PLUGIN.POLYGLOT_FLAG, "Polyglot: speaks and understands every language.")

-- extra fields: formalName, description, bSign, bHidden, bMinor, unknown = {ic = ..., w = ..., y = ..., scream = ...} (a line or a list of lines
-- with %s for the speaker's name, shown to listeners who don't know the language).
function PLUGIN:RegisterLanguage(uniqueID, data)
	data.uniqueID = uniqueID
	data.name = data.name or uniqueID
	data.category = data.category or "Other Languages"
	data.unknown = data.unknown or {}

	if (data.bMinor) then
		self.minorLanguages[uniqueID] = data
	else
		self.languages[uniqueID] = data
	end
end

-- Characters keep their fluency in the saved data while these are off, so turning them back on restores it.
function PLUGIN:SetMinorEnabled(bEnabled)
	for uniqueID, language in pairs(self.minorLanguages) do
		self.languages[uniqueID] = bEnabled and language or nil
	end
end

-- Runs once the saved config is loaded, and on clients again when the server sends them its config.
function PLUGIN:InitializedConfig()
	self:SetMinorEnabled(ix.config.Get("languageMinorEnabled", false))
end

-- Accepts a language ID, name or formal name, ignoring case. Falls back to the shortest name that contains the text.
function PLUGIN:FindLanguage(text)
	text = text:lower()

	if (self.languages[text]) then
		return self.languages[text]
	end

	local found

	for _, language in pairs(self.languages) do
		local name = language.name:lower()

		if (name == text or (language.formalName and language.formalName:lower() == text)) then
			return language
		end

		if (name:find(text, 1, true) and (!found or #language.name < #found.name)) then
			found = language
		end
	end

	return found
end

function PLUGIN:GetFluencyLabel(fluency)
	if (!fluency) then
		return L("languageUnknown")
	end

	for _, level in ipairs(self.fluencyLevels) do
		if (fluency >= level[1]) then
			return L(level[2])
		end
	end
end

ix.util.Include("sh_languages.lua")
ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")

-- The tables above start over on a Lua refresh, which doesn't always run InitializedConfig.
PLUGIN:SetMinorEnabled(ix.config.Get("languageMinorEnabled", false))

-- Languages are kept in the character's data, so only the owner gets them and they save with the character.
-- A language that isn't in the table is unknown, 0 means recognized and 100 means fully fluent.
local CHAR = ix.meta.character

function CHAR:GetLanguages()
	return self:GetData("languages", {})
end

function CHAR:GetLanguageFluency(uniqueID)
	if (self:HasFlags(PLUGIN.POLYGLOT_FLAG)) then
		return 100
	end

	return self:GetLanguages()[uniqueID]
end

-- Anyone with some fluency can speak, it just comes out broken below 100.
function CHAR:CanSpeakLanguage(uniqueID)
	return (self:GetLanguageFluency(uniqueID) or 0) >= 1
end

-- The language plain IC is spoken in. If the chosen one can't be spoken anymore it falls back to the best known one, so
-- forgetting a language never turns someone's speech into something everyone understands.
function PLUGIN:GetSpeakLanguage(character)
	local chosen = self.languages[character:GetData("speakLanguage", "")]

	if (chosen and character:CanSpeakLanguage(chosen.uniqueID)) then
		return chosen
	end

	local best, bestFluency = nil, 0

	for uniqueID, fluency in pairs(character:GetLanguages()) do
		if (self.languages[uniqueID] and fluency > bestFluency) then
			best, bestFluency = self.languages[uniqueID], fluency
		end
	end

	return best
end

-- Every listener is sent their own copy of the line (see SendLanguageMessage), so these don't need CanHear.
for mode, info in pairs(PLUGIN.modes) do
	ix.chat.Register(info.chatType, {
		-- Checked once by SendLanguageMessage instead, since this runs for every listener.
		CanSay = function(self, speaker, text)
			return true
		end,
		OnChatAdd = function(self, speaker, text, bAnonymous, data)
			local language = PLUGIN.languages[data.language]

			if (!language) then return end

			-- Same name and color as the plain chat type, so recognition and the look-at color work like normal.
			local name = bAnonymous and L"someone" or hook.Run("GetCharacterName", speaker, mode) or
				(IsValid(speaker) and speaker:Name() or "Console")

			chat.AddText(ix.chat.classes[mode]:GetColor(speaker, text),
				PLUGIN:FormatLanguageLine(language, mode, name, text, data.understanding))
		end
	})
end

-- Suggestions for the chatbox. Names are exact matches in FindLanguage, so they always give the right language.
local function SuggestLanguages(filter)
	local result = {}

	for uniqueID, language in pairs(PLUGIN.languages) do
		if (!filter or filter(uniqueID)) then
			result[#result + 1] = {text = language.name, description = language.formalName}
		end
	end

	return result
end

local function SuggestAllLanguages()
	return SuggestLanguages()
end

local function SuggestSpokenLanguages(command, client)
	local character = client:GetCharacter()

	return SuggestLanguages(function(uniqueID)
		return character and character:CanSpeakLanguage(uniqueID)
	end)
end

ix.command.Add("SpeakLanguage", {
	description = "@cmdSpeakLanguage",
	alias = {"Lang"},
	arguments = ix.type.text,
	argumentNames = {"language"},
	suggestions = {SuggestSpokenLanguages},
	OnRun = function(self, client, text)
		local language = PLUGIN:FindLanguage(text)

		if (!language) then
			return "@languageNotFound", text
		end

		local character = client:GetCharacter()

		if (!character:CanSpeakLanguage(language.uniqueID)) then
			return "@languageCantSpeak", language.name
		end

		character:SetData("speakLanguage", language.uniqueID)

		return "@languageSpeaking", language.name
	end
})

-- One-off lines in another language, e.g. /L kaimal hello there.
for mode, info in pairs(PLUGIN.modes) do
	ix.command.Add(info.command, {
		description = "@cmdLanguage" .. info.key,
		indicator = info.indicator,
		arguments = {ix.type.string, ix.type.text},
		argumentNames = {"language", "text"},
		suggestions = {SuggestSpokenLanguages},
		OnRun = function(self, client, text, message)
			local language = PLUGIN:FindLanguage(text)

			if (!language) then
				return "@languageNotFound", text
			end

			if (!client:GetCharacter():CanSpeakLanguage(language.uniqueID)) then
				return "@languageCantSpeak", language.name
			end

			PLUGIN:SendLanguageMessage(client, mode, language, message)
		end
	})
end

ix.command.Add("CharSetLanguage", {
	description = "@cmdCharSetLanguage",
	adminOnly = true,
	privilege = "Manage Languages",
	arguments = {
		ix.type.character,
		ix.type.string,
		bit.bor(ix.type.number, ix.type.optional)
	},
	argumentNames = {"character", "language", "fluency"},
	suggestions = {[2] = SuggestAllLanguages},
	OnRun = function(self, client, target, text, fluency)
		local language = PLUGIN:FindLanguage(text)

		if (!language) then
			return "@languageNotFound", text
		end

		fluency = math.Clamp(math.Round(fluency or 100), 0, 100)
		PLUGIN:SetLanguageFluency(target, language.uniqueID, fluency, client)

		return "@languageSet", target:GetName(), language.name, fluency
	end
})

ix.command.Add("CharRemoveLanguage", {
	description = "@cmdCharRemoveLanguage",
	adminOnly = true,
	privilege = "Manage Languages",
	arguments = {ix.type.character, ix.type.string},
	argumentNames = {"character", "language"},
	suggestions = {[2] = SuggestAllLanguages},
	OnRun = function(self, client, target, text)
		local language = PLUGIN:FindLanguage(text)

		if (!language) then
			return "@languageNotFound", text
		end

		if (!target:GetLanguages()[language.uniqueID]) then
			return "@languageNotKnown", target:GetName(), language.name
		end

		PLUGIN:SetLanguageFluency(target, language.uniqueID, nil, client)

		return "@languageRemoved", target:GetName(), language.name
	end
})

ix.command.Add("CharLanguages", {
	description = "@cmdCharLanguages",
	adminOnly = true,
	privilege = "Manage Languages",
	arguments = ix.type.character,
	OnRun = function(self, client, target)
		local list = {}

		for uniqueID, fluency in SortedPairs(target:GetLanguages()) do
			local language = PLUGIN.languages[uniqueID]

			if (language) then
				list[#list + 1] = string.format("%s (%d%%)", language.name, fluency)
			end
		end

		if (#list == 0) then
			return "@languageNoneKnown", target:GetName()
		end

		return "@languageListed", target:GetName(), table.concat(list, ", ")
	end
})

ix.command.Add("LanguageMenu", {
	description = "@cmdLanguageMenu",
	adminOnly = true,
	privilege = "Manage Languages",
	arguments = bit.bor(ix.type.player, ix.type.optional),
	OnRun = function(self, client, target)
		PLUGIN:OpenLanguageMenu(client, target or client)
	end
})
