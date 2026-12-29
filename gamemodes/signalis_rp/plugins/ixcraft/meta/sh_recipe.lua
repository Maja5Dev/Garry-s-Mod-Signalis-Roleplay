
local PLUGIN = PLUGIN
PLUGIN.meta = PLUGIN.meta or {}

-- broken tools don't count, see the item condition plugin
local function FindTool(inventory, uniqueID)
	if (ix.condition) then
		return ix.condition.FindItem(inventory, uniqueID)
	end

	return inventory:HasItem(uniqueID)
end

local RECIPE = PLUGIN.meta.recipe or {}
RECIPE.__index = RECIPE
RECIPE.name = "undefined"
RECIPE.description = "undefined"
RECIPE.uniqueID = "undefined"
RECIPE.category = "Crafting"

function RECIPE:GetName()
	return self.name
end

function RECIPE:GetDescription()
	return self.description
end

function RECIPE:GetSkin()
	return self.skin
end

function RECIPE:GetModel()
	return self.model
end

function RECIPE:PreHook(name, func)
	if (!self.preHooks) then
		self.preHooks = {}
	end

	self.preHooks[name] = func
end

function RECIPE:PostHook(name, func)
	if (!self.postHooks) then
		self.postHooks = {}
	end

	self.postHooks[name] = func
end

function RECIPE:OnCanSee(client)
	local character = client:GetCharacter()

	if (!character) then
		return false
	end

	if (self.preHooks and self.preHooks["OnCanSee"]) then
		local a, b, c, d, e, f = self.preHooks["OnCanSee"](self, client)

		if (a != nil) then
			return a, b, c, d, e, f
		end
	end

	if (self.flag and !character:HasFlags(self.flag)) then
		return false
	end

	if (self.postHooks and self.postHooks["OnCanSee"]) then
		local a, b, c, d, e, f = self.postHooks["OnCanSee"](self, client)

		if (a != nil) then
			return a, b, c, d, e, f
		end
	end

	return true
end

-- Whether an item can be used up as a requirement. Anything that would be a nasty surprise to lose, or that is already
-- used up, doesn't count.
function RECIPE:CanUseItem(item)
	if (item:GetData("equip") or item:GetData("empty") or item:GetData("usedup") or item.bBeingUsed) then
		return false
	end

	-- a cable reel that has been laid out partly
	if (item.cableLength and item:GetData("cable", item.cableLength) < item.cableLength) then
		return false
	end

	-- a box with something in it
	local bagID = item.isBag and item:GetData("id")

	if (bagID) then
		local bag = ix.item.inventories[bagID]

		if (!bag or !table.IsEmpty(bag:GetItems())) then
			return false
		end
	end

	-- paper that has been written on
	if (item.base == "base_writing") then
		local writing = ix.plugin.list["writing"]

		if (item:GetData("owner", 0) != 0 or (writing and writing:GetWrittenPages(item) > 0)) then
			return false
		end
	end

	return true
end

-- The items in an inventory that would be used up, and what there isn't enough of
function RECIPE:FindRequirements(inventory)
	local items, found, missing = {}, {}, {}

	for _, item in pairs(inventory:GetItems()) do
		local uniqueID = item.uniqueID
		local amount = self.requirements and self.requirements[uniqueID]

		if (amount and (found[uniqueID] or 0) < amount and self:CanUseItem(item)) then
			found[uniqueID] = (found[uniqueID] or 0) + 1
			items[#items + 1] = item
		end
	end

	for uniqueID, amount in pairs(self.requirements or {}) do
		if ((found[uniqueID] or 0) < amount) then
			missing[#missing + 1] = uniqueID
		end
	end

	return items, missing
end

function RECIPE:OnCanCraft(client)
	local character = client:GetCharacter()

	if (!character) then
		return false
	end

	if (self.preHooks and self.preHooks["OnCanCraft"]) then
		local a, b, c, d, e, f = self.preHooks["OnCanCraft"](self, client)

		if (a != nil) then
			return a, b, c, d, e, f
		end
	end

	local inventory = character:GetInventory()
	local bHasTools
	local missing = ""

	if (self.flag and !character:HasFlags(self.flag)) then
		return false, "@CraftMissingFlag", self.flag
	end

	local _, missingItems = self:FindRequirements(inventory)

	if (#missingItems > 0) then
		for k, uniqueID in ipairs(missingItems) do
			local itemTable = ix.item.Get(uniqueID)

			missingItems[k] = itemTable and itemTable.name or uniqueID
		end

		return false, "@CraftMissingItem", table.concat(missingItems, ", ")
	end

	for _, uniqueID in pairs(self.tools or {}) do
		if (!FindTool(inventory, uniqueID)) then
			local itemTable = ix.item.Get(uniqueID)
			bHasTools = false

			missing = itemTable and itemTable.name or uniqueID

			break
		end
	end

	if (bHasTools == false) then
		return false, "@CraftMissingTool", missing
	end

	if (self.station and !PLUGIN.craft.IsNearStation(client, self.station)) then
		return false, "@CraftMissingStation", PLUGIN.craft.GetStationName(self.station)
	end

	if (self.postHooks and self.postHooks["OnCanCraft"]) then
		local a, b, c, d, e, f = self.postHooks["OnCanCraft"](self, client)

		if (a != nil) then
			return a, b, c, d, e, f
		end
	end

	return true
end

if (SERVER) then
	function RECIPE:OnCraft(client)
		local bCanCraft, failString, c, d, e, f = self:OnCanCraft(client)

		if (bCanCraft == false) then
			return false, failString, c, d, e, f
		end

		if (self.preHooks and self.preHooks["OnCraft"]) then
			local a, b, c, d, e, f = self.preHooks["OnCraft"](self, client)

			if (a != nil) then
				return a, b, c, d, e, f
			end
		end

		local character = client:GetCharacter()
		local inventory = character:GetInventory()

		for _, itemTable in ipairs((self:FindRequirements(inventory))) do
			itemTable:Remove()
		end

		if (ix.condition) then
			for _, uniqueID in pairs(self.tools or {}) do
				local tool = FindTool(inventory, uniqueID)

				if (tool) then
					ix.condition.WearTool(tool)
				end
			end
		end

		for uniqueID, amount in pairs(self.results or {}) do
			if (istable(amount)) then
				if (amount["min"] and amount["max"]) then
					amount = math.random(amount["min"], amount["max"])
				else
					amount = amount[math.random(1, #amount)]
				end
			end

			for i = 1, amount do
				if (!inventory:Add(uniqueID)) then
					ix.item.Spawn(uniqueID, client)
				end
			end
		end

		if (self.postHooks and self.postHooks["OnCraft"]) then
			local a, b, c, d, e, f = self.postHooks["OnCraft"](self, client)

			if (a != nil) then
				return a, b, c, d, e, f
			end
		end

		return true, "@CraftSuccess", self.GetName and self:GetName() or self.name
	end
end

PLUGIN.meta.recipe = RECIPE
