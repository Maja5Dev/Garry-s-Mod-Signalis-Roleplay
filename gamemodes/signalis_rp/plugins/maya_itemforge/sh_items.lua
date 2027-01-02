local PLUGIN = PLUGIN

-- Lists of other plugins that an item can be in. Called before registering too, editing can take it out of them
local function RemoveFromPlugins(uniqueID)
	for _, medicament in pairs(SH_KAHS_MEDICAMENTS or {}) do
		if (medicament.items) then
			table.RemoveByValue(medicament.items, uniqueID)
		end
	end

	local condition = ix.plugin.Get("maya_item_condition")

	if (condition) then
		condition.tools[uniqueID] = nil
	end

	local crafting = ix.plugin.Get("ixcraft")

	if (crafting) then
		crafting.craft.recipes[uniqueID] = nil
	end
end

local function AddRecipe(uniqueID, definition)
	local crafting = ix.plugin.Get("ixcraft")
	if (!crafting or !definition.recipeItems or definition.archived) then return end

	local recipe = setmetatable({
		uniqueID = uniqueID,
		name = definition.name,
		description = "Craft: " .. definition.name .. ".",
		model = definition.model,
		skin = definition.skin,
		category = ix.item.list[uniqueID].category,
		station = definition.recipeStation,
		requirements = {},
		results = {[uniqueID] = definition.recipeAmount or 1}
	}, crafting.meta.recipe)

	for _, info in ipairs(definition.recipeItems) do
		recipe.requirements[info[1]] = info[2]
	end

	if (definition.recipeTools) then
		recipe.tools = {}

		for _, info in ipairs(definition.recipeTools) do
			recipe.tools[#recipe.tools + 1] = info[1]
		end
	end

	crafting.craft.recipes[uniqueID] = recipe
end

-- The effects of items that don't have anything to do from their base
function PLUGIN:UseItem(client, item)
	local character = client:GetCharacter()

	if (item.useSound) then
		client:EmitSound(item.useSound, 65)
	end

	if (item.useMe) then
		ix.chat.Send(client, "me", item.useMe)
	end

	if (item.useHealth > 0) then
		client:SetHealth(math.max(client:Health(), math.min(client:Health() + item.useHealth, client:GetMaxHealth())))
	end

	if (item.useSanity != 0 and client.AddSanity) then
		client:AddSanity(item.useSanity)
	end

	local give = item.useGive

	-- first, so what it gives can go in the same place
	if (item.useConsume) then
		item:Remove()
	elseif (ix.condition) then
		ix.condition.WearTool(item)
	end

	if (give and !character:GetInventory():Add(give)) then
		ix.item.Spawn(give, client)
	end
end

local function AddUseFunction(item)
	item.functions.ForgeUse = {
		name = item.useName,
		icon = "icon16/wand.png",
		OnRun = function(itemTable)
			local client = itemTable.player
			local character, inventoryID = client:GetCharacter(), itemTable.invID

			client:SetAction(itemTable.useName, itemTable.useTime, function()
				-- a lot can happen in the meantime
				if (!IsValid(client) or !client:Alive() or IsValid(client.ixRagdoll) or client:GetCharacter() != character
					or !ix.item.instances[itemTable.id] or itemTable.invID != inventoryID or !itemTable.useName) then
					return
				end

				PLUGIN:UseItem(client, itemTable)
			end)

			return false
		end,
		OnCanRun = function(itemTable)
			return !IsValid(itemTable.entity) and !(ix.condition and ix.condition.IsBroken(itemTable))
		end
	}
end

-- Makes an item out of a definition, or changes the one that's already there
function PLUGIN:RegisterItem(uniqueID, definition)
	local kind = self:GetKind(definition.kind)
	if (!kind) then return end

	RemoveFromPlugins(uniqueID)

	local old = ix.item.list[uniqueID]
	local item = setmetatable({forged = true, noBusiness = true}, ix.meta.item)

	for _, field in ipairs(self:GetFields(kind.id)) do
		local value = self:GetValue(definition, field)
		if (value == nil) then continue end

		if (field.Apply) then
			field.Apply(item, value, kind)
		else
			item[field.key] = field.invert and -value or value
		end
	end

	-- Helix fills in what's missing from the base, like it does for the ones in files
	ix.item.list[uniqueID] = item
	ix.item.Register(uniqueID, kind.base)
	item = ix.item.list[uniqueID]

	-- every copy of an item looks things up in the old table, so that one has to stay
	if (old) then
		table.Empty(old)

		for k, v in pairs(item) do
			old[k] = v
		end

		ix.item.list[uniqueID] = old
		item = old
	end

	if (item.useName) then
		AddUseFunction(item)
	end

	if (definition.treatsAs and SH_KAHS_MEDICAMENTS and SH_KAHS_MEDICAMENTS[definition.treatsAs]) then
		local medicament = SH_KAHS_MEDICAMENTS[definition.treatsAs]

		medicament.items = medicament.items or {}
		table.insert(medicament.items, uniqueID)
	end

	local condition = ix.plugin.Get("maya_item_condition")

	if (condition and (definition.toolWear or 0) > 0) then
		condition.tools[uniqueID] = definition.toolWear
	end

	AddRecipe(uniqueID, definition)

	-- for the plugins that add something to every item when the gamemode starts
	hook.Run("ItemForged", item)

	return item
end

function PLUGIN:UnregisterItem(uniqueID)
	RemoveFromPlugins(uniqueID)

	self.items[uniqueID] = nil
	ix.item.list[uniqueID] = nil
end

-- A definition to start from, made out of an existing item. Returns nil if it's not one of the kinds
function PLUGIN:GetDefinitionFromItem(item)
	if (self.items[item.uniqueID]) then
		local definition = table.Copy(self.items[item.uniqueID])
		definition.archived = nil

		return definition
	end

	local kind = self:GetKindByBase(item.base)
	if (!kind) then return end

	local definition = {kind = kind.id}

	for _, field in ipairs(self:GetFields(kind.id)) do
		local value

		if (field.Read) then
			value = field.Read(item)
		else
			value = item[field.key]
		end

		if (field.type == "number") then
			value = isnumber(value) and (field.invert and -value or value) or nil
		end

		-- files can have anything in there, like a function or a table of sounds
		if (isnumber(value) or isstring(value) or isbool(value) or field.type == "pages") then
			definition[field.key] = value
		end
	end

	return definition
end
