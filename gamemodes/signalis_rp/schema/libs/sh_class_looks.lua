-- Whether the model of a character already wears its own gear (ownGear in CLASS.models). They start with the usual hat in the
-- inventory instead of wearing it, both at once would clip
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

-- Which bodygroups are the armor of a model, by their index. on is what they are with the armor and off without it.
-- Every model that isn't in here has it as its fourth one. Empty ones have armor that is a part of the body.
local DEFAULT_ARMOR = {on = {[4] = 1}, off = {[4] = 0}}

local ARMOR_GROUPS = {
	-- these wear it at 0
	alf_klbr = {on = {[4] = 0}, off = {[4] = 1}},
	alf_lstr = {on = {[4] = 0}, off = {[4] = 1}},
	choir_thrall_star = {on = {[4] = 0}, off = {[4] = 1}},
	nat_star = {on = {[4] = 0}, off = {[4] = 1}},
	nat_stcr = {on = {[4] = 0}, off = {[4] = 1}},
	vance_shbr = {on = {[4] = 0}, off = {[4] = 1}},

	-- these have vests and pads of their own, the usual armor would clip with them
	adlr_security = {on = {[4] = 0, [10] = 0}, off = {[4] = 0, [10] = 1}},
	arar_engineer = {on = {[4] = 0, [10] = 0}, off = {[4] = 0, [10] = 1}},
	eulr_guard = {on = {[4] = 0, [10] = 0, [11] = 0}, off = {[4] = 0, [10] = 1, [11] = 1}},
	eulr_medic = {on = {[4] = 0, [10] = 0, [11] = 0, [12] = 0}, off = {[4] = 0, [10] = 1, [11] = 1, [12] = 1}},
	klbr_signal = {on = {[4] = 0, [10] = 0, [11] = 0}, off = {[4] = 0, [10] = 2, [11] = 2}},
	lstr_assault = {on = {[4] = 0, [10] = 0}, off = {[4] = 0, [10] = 1}},
	lstr_ranger = {on = {[4] = 0, [10] = 0}, off = {[4] = 0, [10] = 1}},
	star_commander = {on = {[4] = 0, [10] = 0, [11] = 0, [12] = 0}, off = {[4] = 0, [10] = 1, [11] = 1, [12] = 1}},
	stcr_radio = {on = {[4] = 0, [10] = 0, [12] = 0}, off = {[4] = 0, [10] = 1, [12] = 1}},
	orlr = {on = {[4] = 1, [12] = 1}, off = {[4] = 0, [12] = 0}},
	kasr = {
		on = {[11] = 0, [12] = 0, [13] = 0, [14] = 0, [15] = 0, [16] = 0, [17] = 0, [18] = 0},
		off = {[11] = 1, [12] = 1, [13] = 1, [14] = 1, [15] = 1, [16] = 1, [17] = 1, [18] = 1}
	},

	star_corrupted = {on = {}, off = {}},
	stcr_corrupted = {on = {}, off = {}}
}

local function GetArmorGroups(model)
	return ARMOR_GROUPS[string.StripExtension(string.GetFileFromFilename(model:lower()))] or DEFAULT_ARMOR
end

-- Whether a model with these bodygroups has its armor on
local function ShowsArmor(model, groups)
	local off = GetArmorGroups(model).off

	for index, value in pairs(off) do
		if ((tonumber(groups[index] or groups[tostring(index)]) or 0) != value) then
			return true
		end
	end

	return table.IsEmpty(off)
end

-- Gives the armor of a class to a new character. It's equipped if they chose a look that has it on, otherwise it's in the
-- inventory
function ix.class.GiveArmor(character, uniqueID)
	return character:GetInventory():Add(uniqueID, 1, {
		equip = ShowsArmor(character:GetModel(), character:GetData("groups", {}))
	})
end

-- outfits have the names of bodygroups instead of the indexes
local function ToNames(client, groups)
	local names = {}

	for index, value in pairs(groups) do
		names[client:GetBodygroupName(index)] = value
	end

	return names
end

-- For ITEM.bodyGroups of armor. Models with more than one kind of armor get the one back that they took off
function ix.class.GetArmorEquipped(item, client)
	local look = item:GetData("armorLook")

	if (istable(look) and look.model == Schema:GetNormalModel(client:GetModel())) then
		return look.groups
	end

	return ToNames(client, GetArmorGroups(client:GetModel()).on)
end

-- For ITEM.bodyGroupsUnequipped of armor
function ix.class.GetArmorUnequipped(item, client)
	local model = Schema:GetNormalModel(client:GetModel())
	local off = GetArmorGroups(model).off
	local worn = {}

	for index in pairs(off) do
		worn[index] = client:GetBodygroup(index)
	end

	if (!table.IsEmpty(worn) and ShowsArmor(model, worn)) then
		item:SetData("armorLook", {model = model, groups = ToNames(client, worn)})
	end

	return ToNames(client, off)
end
