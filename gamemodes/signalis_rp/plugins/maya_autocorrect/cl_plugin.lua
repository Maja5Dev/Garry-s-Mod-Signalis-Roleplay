local PLUGIN = PLUGIN

ix.option.Add("autocorrect", ix.type.bool, true, {
	category = "chat"
})

-- Commands whose text is something being said or described, and how many arguments come before that text. Chat types like
-- /me and /w are always corrected, every other command is left alone so names and IDs don't get changed.
PLUGIN.textCommands = {
	pm = 1,
	reply = 0,
	event = 0,
	dispatch = 0,
	broadcast = 0,
	radio = 0,
	radioyell = 0,
	radiowhisper = 0,
	tpm = 1,
	tpmit = 1,
	l = 1,
	lw = 1,
	ly = 1,
	ls = 1
}

-- Typing one of these finishes a word. A single dot doesn't, since it could be the middle of a link or "i.e.", so those words
-- are fixed by whatever is typed next.
local SEPARATORS = "[%s,!%?;:\"%)%*]$"
local TRAILING = "[%s,%.!%?;:\"%)%*]*$"

-- Words the player changed back, they're left alone until the message is sent.
PLUGIN.ignoredWords = {}
PLUGIN.lastText = ""

function PLUGIN:IsAutocorrectEnabled()
	return ix.config.Get("autocorrectEnabled", true) and ix.option.Get("autocorrect", true)
end

-- Position where the message itself starts, after any chat prefix or command. nil if the text shouldn't be corrected.
function PLUGIN:GetMessageStart(text)
	-- The OOC prefixes don't need a space after them.
	local _, prefixEnd = text:find("^%.?//")

	if (!prefixEnd) then
		_, prefixEnd = text:find("^%[%[")
	end

	if (prefixEnd) then
		return prefixEnd + 1
	end

	if (text:sub(1, 1) != "/") then
		return 1
	end

	local _, position, name = text:find("^/(%w+)%s+")
	local command = name and ix.command.list[name:lower()]

	if (!command) then return end

	if (command.chatClass) then
		return position + 1
	end

	local skip = self.textCommands[command.uniqueID:lower()]

	if (!skip) then return end

	for _ = 1, skip do
		local _, argumentEnd = text:find("^\"[^\"]*\"%s+", position + 1)

		if (!argumentEnd) then
			_, argumentEnd = text:find("^[^%s\"]+%s+", position + 1)
		end

		if (!argumentEnd) then return end

		position = argumentEnd
	end

	return position + 1
end

-- Returns the fixed word with the same capitalization, or nil if there is nothing to fix.
function PLUGIN:GetCorrection(word)
	local lower = word:lower()
	local correction = self.words[lower]

	if (!correction or self.ignoredWords[lower]) then return end

	if (#word > 1 and word == word:upper()) then
		correction = correction:upper()
	elseif (word:sub(1, 1) != lower:sub(1, 1)) then
		correction = correction:sub(1, 1):upper() .. correction:sub(2)
	end

	if (correction != word) then
		return correction
	end
end

-- Fixes the last word before the given byte. Returns the new text, how many bytes longer it got and the old word.
function PLUGIN:CorrectWordBefore(text, position)
	local messageStart = self:GetMessageStart(text)
	local wordEnd = text:sub(1, position):find(TRAILING) - 1

	if (!messageStart or wordEnd < messageStart) then return end

	local word = text:sub(messageStart, wordEnd):match("[%a']+$")

	if (!word) then return end

	local wordStart = wordEnd - #word + 1

	-- Only whole words, so links, numbers and words with accented letters stay as they are.
	if (wordStart > messageStart) then
		local before = text:sub(messageStart, wordStart - 1)

		if (!before:find("[%s,!%?;:\"%(%*%-]$") and !before:find("%.%.$")) then return end
	end

	local correction = self:GetCorrection(word)

	if (!correction) then return end

	local newText = text:sub(1, wordStart - 1) .. correction .. text:sub(wordEnd + 1)

	if (newText:utf8len() > ix.config.Get("chatMax")) then return end

	return newText, #correction - #word, word
end

local function SetEntryText(entry, text, caretByte)
	PLUGIN.lastText = text

	entry:SetText(text)
	entry:SetCaretPos(text:sub(1, caretByte):utf8len())
end

function PLUGIN:ChatTextChanged(text)
	local entry = IsValid(ix.gui.chat) and ix.gui.chat.entry
	local lastText, lastFix = self.lastText, self.lastFix

	if (!IsValid(entry) or text == lastText) then return end

	self.lastText = text
	self.lastFix = nil

	if (!self:IsAutocorrectEnabled()) then return end

	-- Backspace right after a fix puts the original word back.
	if (lastFix and text == lastFix.undoText) then
		self.ignoredWords[lastFix.word:lower()] = true
		SetEntryText(entry, lastFix.text, lastFix.caret)

		return
	end

	-- Otherwise only react to a single typed character, so pasted text and deleting never change anything.
	if (#text != #lastText + 1) then return end

	local position = 1

	while (position <= #lastText and text:byte(position) == lastText:byte(position)) do
		position = position + 1
	end

	if (text:sub(position + 1) != lastText:sub(position)) then return end

	local typed = text:sub(1, position)

	if (!typed:find(SEPARATORS) and !typed:find("%.%.$")) then return end

	local newText, difference, word = self:CorrectWordBefore(text, position)

	if (!newText) then return end

	local caret = position + difference

	self.lastFix = {
		word = word,
		text = text,
		caret = position,
		undoText = newText:sub(1, caret - 1) .. newText:sub(caret + 1)
	}

	SetEntryText(entry, newText, caret)
end

-- The last word usually has nothing typed after it, so it's fixed when the message is sent.
function PLUGIN:ChatboxCreated()
	local entry = ix.gui.chat.entry
	local OnEnter = entry.OnEnter

	entry.OnEnter = function(panel, ...)
		if (self:IsAutocorrectEnabled()) then
			local text = panel:GetText()
			local newText = self:CorrectWordBefore(text, #text)

			if (newText) then
				SetEntryText(panel, newText, #newText)
			end
		end

		return OnEnter(panel, ...)
	end
end

function PLUGIN:FinishChat()
	self.ignoredWords = {}
	self.lastText = ""
	self.lastFix = nil
end
