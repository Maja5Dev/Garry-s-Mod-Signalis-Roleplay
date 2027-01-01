-- Shows the faceless versions of the Maya models, from signalis_faceless_playermodels. Characters keep their normal model, only
-- what is shown changes, so it can be switched back at any time.

local shown = {}

-- Asked by Helix before a model is shown on a player or in the character menus
function Schema:GetShownModel(model)
	if !ix.config.Get("facelessModels", false) then return end

	local path = model:lower()

	if shown[path] == nil then
		local faceless, count = path:gsub("^models/maya/([^/]+%.mdl)$", "models/maya/noface/%1")

		-- not every model has one, and the addon could be missing
		shown[path] = count > 0 and file.Exists(faceless, "GAME") and faceless or false
	end

	return shown[path] or nil
end

-- The model a faceless one belongs to, for comparing it with the ones of classes
function Schema:GetNormalModel(model)
	local normal, count = model:gsub("^models/maya/noface/", "models/maya/")

	-- a few only exist without a face
	return count > 0 and file.Exists(normal, "GAME") and normal or model
end

ix.config.Add("facelessModels", false, "Whether characters are shown without faces, needs the faceless playermodels addon.", function()
	if CLIENT then return end

	for _, client in ipairs(player.GetAll()) do
		local character = client:GetCharacter()
		if !character then continue end

		local skin, groups = client:GetSkin(), {}

		for i = 0, client:GetNumBodyGroups() - 1 do
			groups[i] = client:GetBodygroup(i)
		end

		client:SetModel(character:GetModel())
		client:SetSkin(skin)

		for k, v in pairs(groups) do
			client:SetBodygroup(k, v)
		end

		client:SetupHands()
	end
end, {
	category = "characters"
})
