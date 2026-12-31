local PLUGIN = PLUGIN

-- The torn shell --

local EARLY = "models/maya/corrupted/early/"
local overlays = {}

-- The materials to draw instead of the normal ones, by their index. false when the model has none, like the ones of the lost.
-- They are only swapped while drawing: submaterials would end up saved in outfits.
local function getOverlay(client)
	local model = client:GetModel()
	if (!model) then return false end

	if (overlays[model] == nil) then
		local overlay = {}

		if (!model:lower():find("models/maya/corrupted/", 1, true)) then
			for i, path in ipairs(client:GetMaterials()) do
				local name = EARLY .. path:gsub("\\", "/"):GetFileFromFilename():lower()

				if (file.Exists("materials/" .. name .. ".vmt", "GAME")) then
					overlay[i - 1] = Material(name)
				end
			end
		end

		overlays[model] = !table.IsEmpty(overlay) and overlay or false
	end

	return overlays[model]
end

local bOverridden = false

local function reset()
	if (!bOverridden) then return end

	bOverridden = false
	render.MaterialOverrideByIndex()
end

function PLUGIN:PrePlayerDraw(client)
	reset()

	if (client:GetVisibleCorruption() < self.VISIBLE) then return end

	local overlay = getOverlay(client)
	if (!overlay) then return end

	for index, material in pairs(overlay) do
		render.MaterialOverrideByIndex(index, material)
	end

	bOverridden = true
end

function PLUGIN:PostPlayerDraw()
	reset()
end

-- another plugin can stop a player from being drawn after the materials were changed
function PLUGIN:PostDrawOpaqueRenderables()
	reset()
end

-- What others notice --

function PLUGIN:PopulateCharacterInfo(client, character, tooltip)
	local stage = client:GetVisibleCorruption()
	if (stage < self.VISIBLE) then return end

	local row = tooltip:AddRow("corruption")
	row:SetText(L("corruptionLook" .. stage))
	row:SetTextColor(derma.GetColor("Error", tooltip))
	row:SizeToContents()
end

local SPEECH = {
	ic = true, w = true, y = true, scream = true, radio = true, radio_yell = true, radio_whisper = true, module_radio = true,
	radio_eavesdrop = true, radio_eavesdrop_yell = true, radio_eavesdrop_whisper = true
}

local NOISE = {"/", "-", "#", "~", "="}

-- Breaks up here and not on the server, because those who hear the same song understand every word
function PLUGIN:BreakUpSpeech(client, info)
	-- the chathead plugin can ask for it first, once is enough
	if (info.bBrokenUp or !isstring(info.text) or !IsValid(client) or client == LocalPlayer()) then return end

	-- what's said out loud arrives as the chat type of the language plugin
	local languages = ix.plugin.Get("maya_languages")
	local mode = languages and languages.chatModes[info.chatType]

	if (!SPEECH[mode or info.chatType]) then return end

	if (mode) then
		local language = languages.languages[info.data.language]

		-- signed with the hands
		if (language and language.bSign) then return end
	end

	local stage = client:GetVisibleCorruption()
	if (stage < self.CONTAGIOUS or !ix.config.Get("corruptionSpeech", true)) then return end
	if (LocalPlayer():IsBioresonant() or LocalPlayer():GetVisibleCorruption() >= self.VISIBLE) then return end

	local chance = stage == self.LOST and 0.45 or 0.12

	info.text = info.text:gsub(utf8.charpattern, function(character)
		if (character != " " and math.random() < chance) then
			return NOISE[math.random(#NOISE)]
		end
	end)
	info.bBrokenUp = true
end

function PLUGIN:MessageReceived(client, info)
	self:BreakUpSpeech(client, info)
end
