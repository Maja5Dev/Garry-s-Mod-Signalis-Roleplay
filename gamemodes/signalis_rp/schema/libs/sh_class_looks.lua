-- Whether the model of a character already wears its own gear (ownGear in CLASS.models). They start with the usual hat or armor in
-- the inventory instead of wearing it, both at once would clip
function ix.class.WearsOwnGear(character)
	local class = ix.class.GetClass(character.vars.class)

	for _, v in ipairs(class and class.models or {}) do
		if (v.mdl == character:GetModel()) then
			return v.ownGear == true
		end
	end

	return false
end

-- Fills CLASS.models with every hair of an outfit, so they don't have to be written out one by one.
-- Models with the same outfit are shown as one in the character creation, with the hairs to choose from above.

-- info: what every one of them has in common, like in CLASS.models
-- groups: the bodygroups of the outfit as [index] = value. The hair is always 1
-- hairs: how many of the hairs can be chosen, starting from the first
function ix.class.AddOutfit(models, info, groups, hairs)
	local outfit = "outfit" .. #models + 1
	local last = 1

	for index in pairs(groups) do
		last = math.max(last, index)
	end

	for hair = 0, hairs - 1 do
		local bodygroups = {} -- not a string, that only has room for one digit each

		for index = 0, last do
			bodygroups[index] = index == 1 and hair or groups[index] or 0
		end

		local model = table.Copy(info)
		model.outfit = outfit
		model.bodygroups = bodygroups

		models[#models + 1] = model
	end
end
