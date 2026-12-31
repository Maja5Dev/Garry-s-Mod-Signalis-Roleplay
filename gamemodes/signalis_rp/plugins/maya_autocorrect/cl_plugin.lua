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

-- How long to wait before suggesting a fix for the word that's still being typed, so "im" doesn't flash up on the way to
-- "important".
local PENDING_DELAY = 0.35

local COLOR_OLD = Color(225, 95, 95)
local COLOR_NEW = Color(255, 255, 255)
local COLOR_HINT = Color(170, 170, 170)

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

-- Letters next to each other on the keyboard.
local NEIGHBORS = {
	q = "wa", w = "qeas", e = "wrsd", r = "etdf", t = "ryfg", y = "tugh", u = "yihj", i = "uojk", o = "ipkl", p = "ol",
	a = "sqwz", s = "adwezx", d = "sferxc", f = "dgrtcv", g = "fhtyvb", h = "gjyubn", j = "hkuinm", k = "jliom", l = "kop",
	z = "xas", x = "zcsd", c = "xvdf", v = "cbfg", b = "vngh", n = "bmhj", m = "njk"
}

local ALPHABET = {}

for i = 97, 122 do
	ALPHABET[#ALPHABET + 1] = string.char(i)
end

-- How bad a guess can be before it's thrown away. Raise these to fix more words, lower them to get fewer wrong guesses. Short
-- words are stricter because they're only one letter away from a lot of other words.
local MAX_SCORE = 12.7
local MAX_SCORE_SHORT = 10.5

PLUGIN.guesses = {}
PLUGIN.names = {}

-- Turns the lists from the cl_data files into tables, the first time they're needed.
function PLUGIN:LoadDictionary()
	self.ranks = {}
	self.valid = {}
	self.typos = {}

	local rank = 0

	for _, list in ipairs(self.commonWords) do
		for word in list:gmatch("%S+") do
			rank = rank + 1
			self.ranks[word] = rank
		end
	end

	for _, list in ipairs(self.validWords) do
		for word in list:gmatch("%S+") do
			self.valid[word] = true
		end
	end

	for _, list in ipairs(self.typoList) do
		for correction, typos in list:gmatch("([^%s:]+):(%S+)") do
			for typo in typos:gmatch("[^,]+") do
				self.typos[typo] = correction
			end
		end
	end
end

-- Names of characters, items, factions and classes are never typos.
function PLUGIN:UpdateNames()
	local names = {}

	local function Add(name)
		if (!isstring(name)) then return end

		for word in name:lower():gmatch("[%a']+") do
			names[word] = true
		end
	end

	for _, client in ipairs(player.GetAll()) do
		local character = client:GetCharacter()

		Add(client:SteamName())

		if (character) then
			Add(character:GetName())
		end
	end

	for _, list in ipairs({ix.item.list, ix.faction.indices, ix.class.list}) do
		for _, info in pairs(list) do
			Add(info.name)
		end
	end

	self.names = names
end

-- Finds the most likely word that is a single mistake away: two swapped letters, or one missing, extra or wrong letter.
function PLUGIN:GuessWord(word)
	local length = #word

	-- Things like "hmph" and "nooo" aren't typos.
	if (length < 4 or length > 20 or word:find("[^a-z]") or !word:find("[aeiouy]")) then return end

	for i = 1, length - 2 do
		if (word:byte(i) == word:byte(i + 1) and word:byte(i) == word:byte(i + 2)) then return end
	end

	local ranks = self.ranks
	local best
	local bestScore = length < 5 and MAX_SCORE_SHORT or MAX_SCORE

	-- Lower is better. Common words and common kinds of mistakes win.
	local function Try(candidate, cost)
		local rank = ranks[candidate]

		if (!rank) then return end

		local score = cost * 2 + math.log(rank + 20)

		if (score < bestScore) then
			bestScore = score
			best = candidate
		end
	end

	for i = 1, length do
		local before, letter, after = word:sub(1, i - 1), word:sub(i, i), word:sub(i + 1)
		local previous, following = word:sub(i - 1, i - 1), after:sub(1, 1)
		local bVowel = letter:find("[aeiouy]")
		-- People rarely get the first letter wrong.
		local extra = i == 1 and 1 or 0

		if (i == 1) then
			previous = ""
		end

		if (following != "" and following != letter) then
			Try(before .. following .. letter .. after:sub(2), 0.8)
		end

		Try(before .. after, (letter == previous and 0.8 or 1.3) + extra)

		for _, other in ipairs(ALPHABET) do
			if (other != letter) then
				local cost = 2

				if (NEIGHBORS[letter]:find(other, 1, true)) then
					cost = 1.4
				elseif (bVowel and other:find("[aeiouy]")) then
					cost = 1.3
				end

				Try(before .. other .. after, cost + extra)
			end

			Try(before .. other .. letter .. after, ((other == previous or other == letter) and 0.9 or 1.2) + extra)
		end
	end

	for _, other in ipairs(ALPHABET) do
		Try(word .. other, other == word:sub(-1) and 0.9 or 1.2)
	end

	return best
end

-- Returns the fixed word with the same capitalization, or nil if there is nothing to fix.
function PLUGIN:GetCorrection(word, bName)
	if (!self.ranks) then
		self:LoadDictionary()
	end

	local lower = word:lower()
	local bUpper = #word > 1 and word == word:upper()
	local correction = self.words[lower]

	if (!correction) then
		if (self.ranks[lower] or self.valid[lower] or self.names[lower]) then return end

		correction = self.typos[lower]

		-- Short words in all caps are usually abbreviations.
		if (!correction and !bName and !(bUpper and #word < 5)) then
			if (self.guesses[lower] == nil) then
				self.guesses[lower] = self:GuessWord(lower) or false
			end

			correction = self.guesses[lower]
		end
	end

	if (!correction) then return end

	if (bUpper) then
		correction = correction:upper()
	elseif (word:sub(1, 1) != lower:sub(1, 1)) then
		correction = correction:sub(1, 1):upper() .. correction:sub(2)
	end

	if (correction != word) then
		return correction
	end
end

-- Finds every word in the message that can be fixed, in the order they were written.
function PLUGIN:GetCorrections(text)
	local corrections = {}
	local messageStart = self:GetMessageStart(text)

	if (!messageStart) then return corrections end

	local length = text:utf8len()
	local maxLength = ix.config.Get("chatMax")
	local position = messageStart

	while (true) do
		local first, last = text:find("[%a']+", position)

		if (!first) then break end

		position = last + 1

		-- Only whole words, so links, numbers and words with accented letters stay as they are.
		local before = text:sub(messageStart, first - 1)
		local after = text:sub(last + 1)
		local bStarts = before == "" or before:find("[%s,!%?;:\"%(%*%-]$") or before:find("%.%.$")
		local bEnds = after == "" or after:find("^[%s,!%?;:\"%)%*]") or after:find("^%.$") or after:find("^%.[^%w]")

		if (bStarts and bEnds) then
			local word = text:sub(first, last)
			-- A capital letter in the middle of a sentence is probably a name.
			local bName = word:find("^%u") and before:find("%S") and !before:find("[%.!%?\"%*]%s*$")
			local correction = self:GetCorrection(word, bName)
			local newLength = correction and length + #correction - #word

			if (correction and newLength <= maxLength) then
				length = newLength

				corrections[#corrections + 1] = {
					first = first,
					last = last,
					word = word,
					correction = correction,
					-- Nothing after it yet, so the player might still be typing it.
					bPending = after == "" or after == "."
				}
			end
		end
	end

	return corrections
end

-- Returns the text with all of the corrections in it, and where the caret (in bytes) should end up.
function PLUGIN:ApplyCorrections(text, corrections, caret)
	local parts = {}
	local position = 1
	local newCaret = caret

	for _, v in ipairs(corrections) do
		parts[#parts + 1] = text:sub(position, v.first - 1)
		parts[#parts + 1] = v.correction
		position = v.last + 1

		if (caret >= v.last) then
			newCaret = newCaret + #v.correction - #v.word
		elseif (caret >= v.first) then
			-- The caret was inside of the word, move it to the end.
			newCaret = newCaret + v.last - caret + #v.correction - #v.word
		end
	end

	parts[#parts + 1] = text:sub(position)

	return table.concat(parts), newCaret
end

-- The bar above the text entry that shows what pressing tab is going to change.
local PANEL = {}

function PANEL:Init()
	self.corrections = {}
	self:SetMouseInputEnabled(false)
	self:SetVisible(false)
end

function PANEL:SetCorrections(corrections)
	local bVisible = #corrections > 0

	-- Keep the old ones when hiding, there's nothing to draw anyway.
	if (bVisible) then
		self.corrections = corrections
	end

	if (self:IsVisible() == bVisible) then return end

	local chatPanel = self:GetParent()
	local tab = chatPanel.tabs:GetActiveTab()
	local scrollBar = tab and tab:GetVBar()
	local bAtBottom = scrollBar and scrollBar:GetScroll() >= scrollBar.CanvasSize - 1

	self:SetVisible(bVisible)
	chatPanel:InvalidateLayout(true)

	-- The messages just got more or less room, so make sure the newest one doesn't end up hidden.
	if (bAtBottom) then
		chatPanel.tabs:InvalidateLayout(true)
		tab:InvalidateLayout(true)
		tab:ScrollToBottom()
	end
end

local function DrawBarText(text, x, y, color)
	surface.SetTextColor(color)
	surface.SetTextPos(x, y)
	surface.DrawText(text)
end

function PANEL:Paint(width, height)
	Schema.ui.DrawBox(0, 0, width, height, Schema.ui.black, Schema.ui.line, 0, 0.85)

	surface.SetFont("ixChatFont")

	local hint = L("autocorrectHint")
	local hintWidth, textHeight = surface.GetTextSize(hint)
	local y = math.floor((height - textHeight) * 0.5)
	local moreWidth = surface.GetTextSize("+99")
	local limit = width - hintWidth - 20
	local x = 6

	DrawBarText(hint, width - hintWidth - 6, y, COLOR_HINT)

	-- Newest first, so the word that was just typed is always visible.
	for i = #self.corrections, 1, -1 do
		local info = self.corrections[i]
		local oldWidth = surface.GetTextSize(info.word)
		local newWidth = surface.GetTextSize(info.correction)
		local entryWidth = oldWidth + 6 + newWidth
		local reserved = i > 1 and moreWidth + 16 or 0

		if (x + entryWidth + reserved > limit) then
			DrawBarText("+" .. i, x, y, COLOR_HINT)

			break
		end

		DrawBarText(info.word, x, y, COLOR_OLD)
		surface.SetDrawColor(COLOR_OLD)
		surface.DrawRect(x, y + math.floor(textHeight * 0.55), oldWidth, 1)

		DrawBarText(info.correction, x + oldWidth + 6, y, COLOR_NEW)

		x = x + entryWidth + 16
	end
end

vgui.Register("ixAutocorrectBar", PANEL, "Panel")

function PLUGIN:SetSuggestions(corrections)
	local bar = IsValid(ix.gui.chat) and ix.gui.chat.autocorrectBar

	if (IsValid(bar)) then
		bar:SetCorrections(corrections)
	end
end

function PLUGIN:ChatTextChanged(text)
	timer.Remove("ixAutocorrectPending")

	if (!self:IsAutocorrectEnabled()) then
		self:SetSuggestions({})

		return
	end

	local corrections = self:GetCorrections(text)
	local finished = {}

	for _, v in ipairs(corrections) do
		if (!v.bPending) then
			finished[#finished + 1] = v
		end
	end

	self:SetSuggestions(finished)

	if (#finished != #corrections) then
		timer.Create("ixAutocorrectPending", PENDING_DELAY, 1, function()
			self:SetSuggestions(corrections)
		end)
	end
end

-- Applies everything that can be fixed. Returns true if anything changed.
function PLUGIN:AcceptSuggestions(chatPanel)
	if (!self:IsAutocorrectEnabled()) then return false end

	local entry = chatPanel.entry
	local text = entry:GetText()
	local corrections = self:GetCorrections(text)

	if (#corrections == 0) then return false end

	local caret = entry:GetCaretPos()
	local caretByte = caret > 0 and #text:utf8sub(1, caret) or 0
	local newText, newCaret = self:ApplyCorrections(text, corrections, caretByte)

	entry:SetText(newText)
	entry:SetCaretPos(newText:sub(1, newCaret):utf8len())

	-- SetText doesn't call this by itself. It also updates the suggestions.
	chatPanel:OnTextChanged(newText)

	return true
end

function PLUGIN:ChatboxCreated()
	local chatPanel = ix.gui.chat
	local entry = chatPanel.entry

	local bar = chatPanel:Add("ixAutocorrectBar")
	bar:SetZPos(3) -- above the text entry and the command preview
	bar:Dock(BOTTOM)
	bar:DockMargin(4, 0, 4, 4)
	bar:SetTall(entry:GetTall())

	chatPanel.autocorrectBar = bar

	local OnKeyCodeTyped = entry.OnKeyCodeTyped

	entry.OnKeyCodeTyped = function(panel, key, ...)
		-- There are never any suggestions while a command name is being typed, so tab still goes through the command list.
		-- Command arguments have their own suggestions, tab goes through those first.
		local bArguments = IsValid(chatPanel.suggestions) and chatPanel.suggestions:IsOpen()

		if (key == KEY_TAB and !bArguments and self:AcceptSuggestions(chatPanel)) then
			return true
		end

		return OnKeyCodeTyped(panel, key, ...)
	end
end

function PLUGIN:StartChat()
	self:UpdateNames()
end

function PLUGIN:FinishChat()
	self.guesses = {}
	timer.Remove("ixAutocorrectPending")
	self:SetSuggestions({})
end
