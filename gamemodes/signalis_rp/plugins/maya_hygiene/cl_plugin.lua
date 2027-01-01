local PLUGIN = PLUGIN

local TEXTURE = "signalis/dirt"
-- how much of the dirt shows for each look, and what the clothes and skin are tinted with
local BLEND = {0.55, 1}
local TINT = {"[0.9 0.87 0.82]", "[0.74 0.68 0.6]"}

-- faces would look broken, not dirty
local CLEAN = {"eye", "mouth", "brow"}

local dirtyMaterials = {}
local overlays = {}

local function IsAlwaysClean(path)
	local name = path:gsub("\\", "/"):GetFileFromFilename():lower()

	for _, part in ipairs(CLEAN) do
		if (name:find(part, 1, true)) then
			return true
		end
	end

	return false
end

-- A copy of a material with dirt on it, or false if it can't have any. Made from the material's own file, so every model that
-- has normal materials can get dirty.
local function CreateDirtyMaterial(path, look)
	local text = !IsAlwaysClean(path) and file.Read("materials/" .. path .. ".vmt", "GAME")
	if (!text or (text:match("^%s*\"?([%w_]+)") or ""):lower() != "vertexlitgeneric") then return false end

	local values = {}

	-- without proxies and the parts for old graphics cards
	for key, value in pairs(util.KeyValuesToTable(text)) do
		if (!istable(value)) then
			values[key] = value
		end
	end

	if (!values["$basetexture"]) then return false end

	values["$color2"] = TINT[look]

	-- an older version of the content addon doesn't have it
	if (file.Exists("materials/" .. TEXTURE .. ".vtf", "GAME")) then
		values["$detail"] = TEXTURE
		values["$detailscale"] = 2
		values["$detailblendmode"] = 2 -- over the texture, darkening it wouldn't show on black clothes
		values["$detailblendfactor"] = BLEND[look]
	end

	return CreateMaterial("ixDirt" .. look .. "_" .. path:gsub("[^%w]", "_"), "VertexLitGeneric", values)
end

-- the materials to draw instead of the normal ones, by their index
local function GetOverlay(entity, look)
	local model = entity:GetModel()
	if (!model) then return {} end

	local id = look .. model

	if (!overlays[id]) then
		local overlay = {}

		for i, path in ipairs(entity:GetMaterials()) do
			local materialID = look .. path

			if (dirtyMaterials[materialID] == nil) then
				dirtyMaterials[materialID] = CreateDirtyMaterial(path, look)
			end

			overlay[i - 1] = dirtyMaterials[materialID] or nil
		end

		overlays[id] = overlay
	end

	return overlays[id]
end

local bOverridden = false

-- Swaps the materials while something with the model of the client is drawn, like the corruption does
function PLUGIN:StartDirt(client, entity)
	local look = self:GetLook(client)

	-- the torn shell of the corrupted uses the same thing
	if (look == 0 or client:GetVisibleCorruption() >= ix.plugin.Get("maya_corruption").VISIBLE) then return end

	for index, material in pairs(GetOverlay(entity, look)) do
		render.MaterialOverrideByIndex(index, material)
	end

	bOverridden = true
end

function PLUGIN:EndDirt()
	if (!bOverridden) then return end

	bOverridden = false
	render.MaterialOverrideByIndex()
end

function PLUGIN:PrePlayerDraw(client)
	self:EndDirt()
	self:StartDirt(client, client)
end

function PLUGIN:PostPlayerDraw()
	self:EndDirt()
end

-- another plugin can stop a player from being drawn after the materials were changed
function PLUGIN:PostDrawOpaqueRenderables()
	self:EndDirt()
end

function PLUGIN:PopulateCharacterInfo(client, character, tooltip)
	local look = self:GetLook(client)
	if (look == 0) then return end

	local row = tooltip:AddRow("hygiene")
	row:SetText(L("hygieneLook" .. look))
	row:SizeToContents()
end
