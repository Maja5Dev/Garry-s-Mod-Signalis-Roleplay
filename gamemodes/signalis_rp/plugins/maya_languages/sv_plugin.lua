local PLUGIN = PLUGIN

util.AddNetworkString("ixLanguageMenu")
util.AddNetworkString("ixLanguageMenuSave")

ix.log.AddType("languageChat", function(client, mode, language, text)
	return string.format("[%s] %s: %s", language, client:Name(), text)
end)

ix.log.AddType("languageSet", function(client, target, language, fluency)
	if (fluency) then
		return string.format("%s set %s's %s to %d%%.", client:Name(), target, language, fluency)
	end

	return string.format("%s removed %s from %s.", client:Name(), language, target)
end)

ix.log.AddType("languageMenu", function(client, target)
	return string.format("%s edited the languages of %s.", client:Name(), target)
end)

-- fluency nil removes the language.
function PLUGIN:SetLanguageFluency(character, uniqueID, fluency, client)
	local languages = table.Copy(character:GetLanguages())
	languages[uniqueID] = fluency

	character:SetData("languages", languages)
	hook.Run("CharacterLanguageChanged", character, uniqueID, fluency)

	if (IsValid(client)) then
		ix.log.Add(client, "languageSet", character:GetName(), self.languages[uniqueID].name, fluency)
	end
end

-- Old language IDs that were renamed or merged, and what they are called now.
local RENAMED_LANGUAGES = {
	polska = "polish",
	suomi = "finnish",
	magyar = "hungarian",
	hayeren = "armenian",
	amharinya = "amharic",
	deutsch = "old_german",
	german = "old_german",
	nihongo = "japanese",
	hanguko = "korean",
	euskara = "basque",
	shqip = "albanian",
	kartuli = "georgian",
	azrbaycan = "azerbaijani",
	oromoo = "oromo",
	bamanankan = "bambara",
	kalaallisut = "greenlandic",
	anishinaabemowin = "ojibwe",
	olelo = "hawaiian"
}

-- Moves a character's old language IDs to the new ones, keeping the higher fluency if they knew both.
local function UpdateRenamedLanguages(character)
	local languages = table.Copy(character:GetLanguages())
	local bChanged = false

	for oldID, newID in pairs(RENAMED_LANGUAGES) do
		if (languages[oldID]) then
			languages[newID] = math.max(languages[oldID], languages[newID] or 0)
			languages[oldID] = nil
			bChanged = true
		end
	end

	if (bChanged) then
		character:SetData("languages", languages)
	end

	local speaking = RENAMED_LANGUAGES[character:GetData("speakLanguage", "")]

	if (speaking) then
		character:SetData("speakLanguage", speaking)
	end
end

-- Whether the character knows any language that isn't disabled.
local function KnowsAnyLanguage(character)
	for uniqueID in pairs(character:GetLanguages()) do
		if (PLUGIN.languages[uniqueID]) then
			return true
		end
	end

	return false
end

-- Characters that know no enabled languages get the server's default one, this also covers newly created characters.
function PLUGIN:CharacterLoaded(character)
	UpdateRenamedLanguages(character)

	local default = self.languages[ix.config.Get("languageDefault", "")]

	if (default and !KnowsAnyLanguage(character)) then
		self:SetLanguageFluency(character, default.uniqueID, 100)
		character:SetData("speakLanguage", default.uniqueID)
	end
end

-- How much of a line the listener understands, from 0 to 100. Listening is easier than speaking, so a listener who
-- knows half a language follows a fluent speaker, while a beginner speaker is hard to follow for everyone.
local function GetReadability(speakerFluency, listenerFluency)
	local speaker, listener = speakerFluency / 100, listenerFluency / 100

	return math.Clamp(math.Round(150 * speaker ^ 1.2 * listener ^ 0.5), 1, 100)
end

-- Words the listener didn't catch become question marks, punctuation is kept so the line still reads like a sentence.
local function MaskText(text, readability)
	return (text:gsub("%S+", function(word)
		if (math.random(100) <= readability) then return end

		return (word:gsub("[%w\128-\255]+", function(letters)
			return string.rep("?", utf8.len(letters) or #letters)
		end))
	end))
end

-- What a listener gets of the line. The text is worked out here so clients are never sent words they don't understand.
function PLUGIN:GetHeardText(speaker, listener, language, speakerFluency, text)
	if (listener == speaker) then
		return text, "full"
	end

	local fluency = listener:GetCharacter():GetLanguageFluency(language.uniqueID)

	if (!fluency) then
		return "", "unknown"
	elseif (fluency == 0) then
		return "", "recognized"
	end

	local readability = GetReadability(speakerFluency, fluency)

	if (readability >= 100) then
		return text, "full"
	end

	return MaskText(text, readability), "partial"
end

-- Sign languages need the listener to be facing the speaker with nothing in between. Glass doesn't block, since
-- translucent brushes are CONTENTS_WINDOW which MASK_OPAQUE leaves out.
function PLUGIN:CanSeeSigning(speaker, listener)
	if (listener == speaker) then
		return true
	end

	local eyePos = listener:EyePos()
	local target = speaker:GetPos() + speaker:OBBCenter()

	if (listener:GetAimVector():Dot((target - eyePos):GetNormalized()) < 0) then
		return false
	end

	return !util.TraceLine({
		start = eyePos,
		endpos = target,
		filter = {listener, speaker},
		mask = MASK_OPAQUE
	}).Hit
end

-- Sends the line to each listener on its own, with only the part of it they understand.
function PLUGIN:SendLanguageMessage(speaker, mode, language, text, bAnonymous)
	-- The language chat types skip CanSay, otherwise a dead speaker would be told off once per listener.
	if (!speaker:Alive()) then
		speaker:NotifyLocalized("noPerm")
		return
	end

	local rawText = text

	-- Done before masking, since Helix would otherwise format and cut the masked text differently for each listener.
	text = text:gsub("%s+", " "):Trim():utf8sub(1, ix.config.Get("chatMax"))

	if (text == "") then return end

	if (ix.config.Get("chatAutoFormat") and hook.Run("CanAutoFormatMessage", speaker, mode, text)) then
		text = ix.chat.Format(text)
	end

	local info = self.modes[mode]
	local range = ix.config.Get("chatRange", 280) * info.range

	if (language.bSign) then
		range = range * ix.config.Get("languageSignRange", 0.5)
	end

	local speakerPos = speaker:GetPos()
	local receivers = {}

	for _, listener in player.Iterator() do
		if (!listener:GetCharacter() or listener:GetPos():DistToSqr(speakerPos) > range * range) then continue end
		if (language.bSign and !self:CanSeeSigning(speaker, listener)) then continue end

		receivers[#receivers + 1] = listener
	end

	-- Run once with the plain chat type like Helix would, so things like the schema's voice lines still play and
	-- replace the text. The language chat types sent below don't match those hooks. The language is only passed here.
	text = hook.Run("PlayerMessageSend", speaker, mode, text, bAnonymous, receivers, rawText, language) or text

	local speakerFluency = speaker:GetCharacter():GetLanguageFluency(language.uniqueID) or 0

	for _, listener in ipairs(receivers) do
		local heard, understanding = self:GetHeardText(speaker, listener, language, speakerFluency, text)

		ix.chat.Send(speaker, info.chatType, heard, bAnonymous, {listener}, {
			language = language.uniqueID,
			understanding = understanding
		})
	end

	ix.log.Add(speaker, "languageChat", mode, language.name, text)
end

-- Plain IC, whispers, yells and screams are spoken in the character's language. This catches them before Helix sends them, so
-- other plugins that send "ic" go through it as well.
function PLUGIN:PrePlayerMessageSend(client, chatType, text, bAnonymous)
	if (!self.modes[chatType]) then return end

	local character = client:GetCharacter()
	local language = character and self:GetSpeakLanguage(character)

	if (!language) then return end

	self:SendLanguageMessage(client, chatType, language, text, bAnonymous)

	return false
end

function PLUGIN:OpenLanguageMenu(client, target)
	local character = target:GetCharacter()

	if (!character) then
		client:NotifyLocalized("charNoExist")
		return
	end

	net.Start("ixLanguageMenu")
		net.WriteEntity(target)
		net.WriteTable(character:GetLanguages())
	net.Send(client)
end

net.Receive("ixLanguageMenuSave", function(length, client)
	if (!CAMI.PlayerHasAccess(client, "Helix - Manage Languages", nil)) then return end

	local target = net.ReadEntity()
	local languages = net.ReadTable()
	local character = IsValid(target) and target:IsPlayer() and target:GetCharacter()

	if (!character) then return end

	-- Only keep real languages with a sane fluency, the table comes from the client.
	local clean = {}

	for uniqueID, fluency in pairs(languages) do
		if (PLUGIN.languages[uniqueID] and isnumber(fluency)) then
			clean[uniqueID] = math.Clamp(math.Round(fluency), 0, 100)
		end
	end

	-- Disabled languages aren't in the menu, so keep what the character had instead of wiping it.
	for uniqueID, fluency in pairs(character:GetLanguages()) do
		if (!PLUGIN.languages[uniqueID]) then
			clean[uniqueID] = fluency
		end
	end

	character:SetData("languages", clean)
	hook.Run("CharacterLanguageChanged", character)

	ix.log.Add(client, "languageMenu", character:GetName())
	client:NotifyLocalized("languageMenuSaved", character:GetName())
end)
