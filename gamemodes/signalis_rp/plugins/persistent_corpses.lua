
local PLUGIN = PLUGIN

PLUGIN.name = "Persistent Corpses"
PLUGIN.author = "`impulse"
PLUGIN.description = "Makes player corpses stay on the map after the player has respawned."
PLUGIN.license = [[
Copyright 2018 - 2020 Igor Radovanovic

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
]]
PLUGIN.readme = [[
Makes player corpses stay on the map after the player has respawned. Everything the player carried stays on the body until
someone takes it, and bodies with items on them are saved with the map. People who are downed can be searched too.

Hold the sprint key and press use while looking at a body to search it.

## Keeping items
Players keep their items if the `dropItemsOnDeath` config is `false`. To let them keep a single item, add
`ITEM.bDropOnDeath = false` to it.
]]

PLUGIN.hardCorpseMax = 64

ix.lang.AddTable("english", {
	corpse = "Corpse",
	corpseSearchHint = "%s + %s to search",
	searchingCorpse = "Searching corpse..."
})

ix.config.Add("persistentCorpses", true, "Whether or not corpses remain on the map after a player dies and respawns.", nil, {
	category = "Persistent Corpses"
})

ix.config.Add("corpseMax", 8, "Maximum number of empty corpses that are allowed to be spawned. The ones with items always stay.", nil, {
	data = {min = 0, max = PLUGIN.hardCorpseMax},
	category = "Persistent Corpses"
})

ix.config.Add("corpseDecayTime", 60, "How long it takes for an empty corpse to decay in seconds. Set to 0 to never decay.", nil, {
	data = {min = 0, max = 1800},
	category = "Persistent Corpses"
})

ix.config.Add("corpseSearchTime", 1, "How long it takes to search a corpse or someone who is downed.", nil, {
	data = {min = 0, max = 60},
	category = "Persistent Corpses"
})

ix.config.Add("dropItemsOnDeath", true, "Whether or not players leave their items on their corpse.", nil, {
	category = "Persistent Corpses"
})

local SEARCH_DISTANCE = 96

-- The body the client is looking at, and who is in it if they're only downed
local function GetSearchTarget(client)
	local data = {}
		data.start = client:GetShootPos()
		data.endpos = data.start + client:GetAimVector() * SEARCH_DISTANCE
		data.filter = client
	local entity = util.TraceLine(data).Entity

	if (!IsValid(entity) or !entity:IsRagdoll()) then return end

	if (entity:GetNetVar("corpse")) then
		return entity
	end

	-- corpses still know who they were, so make sure it's the body they're in
	local owner = entity:GetNetVar("player")

	if (IsValid(owner) and owner != client and owner:Alive() and owner:GetNetVar("kahsDowned") == entity:EntIndex()) then
		return entity, owner
	end
end

if (SERVER) then
	util.AddNetworkString("ixCorpseSearch")

	-- wide enough for a few worn items next to what was in the inventory
	local MIN_WIDTH = 8
	-- in case the model of a saved corpse doesn't exist anymore
	local FALLBACK_MODEL = "models/player/group01/male_01.mdl"

	PLUGIN.corpses = PLUGIN.corpses or {}

	ix.log.AddType("corpseSearch", function(client, name)
		return string.format("%s searched the body of %s.", client:Name(), name)
	end, FLAG_NORMAL)

	-- disable the regular hl2 ragdolls
	function PLUGIN:ShouldSpawnClientRagdoll(client)
		return false
	end

	function PLUGIN:PlayerSpawn(client)
		client:SetLocalVar("ragdoll", nil)
	end

	function PLUGIN:ShouldRemoveRagdollOnDeath(client)
		return false
	end

	function PLUGIN:PlayerInitialSpawn(client)
		self:CleanupCorpses()
	end

	-- Also true while the items are still being moved to it
	function PLUGIN:HasItems(corpse)
		return corpse.bFilling or (corpse.ixInventory != nil and !table.IsEmpty(corpse.ixInventory:GetItems(true)))
	end

	-- Removes the oldest empty corpses if there are too many
	function PLUGIN:CleanupCorpses(maxCorpses)
		maxCorpses = maxCorpses or ix.config.Get("corpseMax", 8)

		local empty = {}

		for _, v in ipairs(self.corpses) do
			if (IsValid(v) and !self:HasItems(v) and !(v.ixInventory and ix.storage.InUse(v.ixInventory))) then
				empty[#empty + 1] = v
			end
		end

		for i = 1, #empty - maxCorpses do
			empty[i]:Remove()
		end
	end

	-- Corpses only decay once there's nothing left on them
	function PLUGIN:StartDecay(corpse)
		local decayTime = ix.config.Get("corpseDecayTime", 60)

		if (decayTime <= 0 or self:HasItems(corpse)) then return end

		timer.Create("ixCorpseDecay" .. corpse:EntIndex(), decayTime, 1, function()
			if (!IsValid(corpse) or self:HasItems(corpse)) then return end

			-- starts again when they close it
			if (corpse.ixInventory and ix.storage.InUse(corpse.ixInventory)) then return end

			corpse:Remove()
		end)
	end

	local function DeleteInventory(inventory)
		-- bags have their own inventory to delete
		for _, item in pairs(inventory:GetItems()) do
			if (item.isBag and item.OnRemoved) then
				item:OnRemoved()
			end
		end

		ix.item.inventories[inventory:GetID()] = nil

		local query = mysql:Delete("ix_items")
			query:Where("inventory_id", inventory:GetID())
		query:Execute()

		query = mysql:Delete("ix_inventories")
			query:Where("inventory_id", inventory:GetID())
		query:Execute()
	end

	function PLUGIN:AddCorpse(corpse)
		self.corpses[#self.corpses + 1] = corpse

		corpse:CallOnRemove("ixPersistentCorpse", function(ragdoll)
			table.RemoveByValue(self.corpses, ragdoll)
			timer.Remove("ixCorpseDecay" .. ragdoll:EntIndex())

			local inventory = ragdoll.ixInventory
			if (!inventory) then return end

			ix.storage.Close(inventory)

			-- it's only gone until the map is loaded again
			if (ix.shuttingDown or ragdoll.ixIsSafe) then return end

			DeleteInventory(inventory)
			self:SaveCorpses()
		end)
	end

	function PLUGIN:SetupInventory(corpse, inventory)
		-- not a bag, those can't hold other bags
		inventory.vars.isBag = nil
		inventory.vars.isCorpse = true

		corpse.ixInventory = inventory
		-- so clients know that it can be searched
		corpse:SetNetVar("corpse", true)
	end

	-- Makes a client stop looking through someone's things
	local function CloseStorage(client)
		local inventory = client.ixOpenStorage

		if (!inventory or !inventory.storageInfo) then return end

		net.Start("ixStorageExpired")
			net.WriteUInt(inventory:GetID(), 32)
		net.Send(client)

		ix.storage.RemoveReceiver(client, inventory)
	end

	-- Not ix.storage.Close, that would also take the inventory away from its owner
	local function CloseSearches(client)
		local character = client:GetCharacter()
		local inventory = character and character:GetInventory()

		if (!inventory) then return end

		for _, v in ipairs(inventory:GetReceivers()) do
			if (v != client and v.ixOpenStorage == inventory) then
				CloseStorage(v)
			end
		end
	end

	-- When someone falls over or gets back up
	function PLUGIN:OnCharacterFallover(client, entity, bFallenOver)
		if (bFallenOver) then
			CloseStorage(client)
		else
			CloseSearches(client)
		end
	end

	function PLUGIN:PlayerDisconnected(client)
		CloseStorage(client)
		CloseSearches(client)
	end

	function PLUGIN:DoPlayerDeath(client, attacker, damageinfo)
		CloseStorage(client)
		CloseSearches(client)

		if (!ix.config.Get("persistentCorpses", true)) then
			return
		end

		if (hook.Run("ShouldSpawnPlayerCorpse") == false) then
			return
		end

		if (ix.config.Get("corpseMax", 8) == 0) then
			return
		end

		local entity = IsValid(client.ixRagdoll) and client.ixRagdoll or client:CreateServerRagdoll()

		entity:RemoveCallOnRemove("fixer")
		entity:CallOnRemove("ixCorpseOwner", function()
			if (IsValid(client) and !client:Alive()) then
				client:SetLocalVar("ragdoll", nil)
			end
		end)

		-- remove reference to ragdoll so it isn't removed on spawn when SetRagdolled is called
		client.ixRagdoll = nil
		-- remove reference to the player so no more damage can be dealt
		entity.ixPlayer = nil

		entity.ownerName = client:Name()
		self:AddCorpse(entity)

		hook.Run("OnPlayerCorpseCreated", client, entity)

		-- clean up old corpses after we've added this one
		self:CleanupCorpses()
	end

	function PLUGIN:RemoveEquippableItem(client, item)
		if (item.Unequip) then
			item:Unequip(client)
		elseif (item.RemoveOutfit) then
			item:RemoveOutfit(client)
		elseif (item.RemovePart) then
			item:RemovePart(client)
		elseif (item.functions.EquipUn) then
			-- modules only have the option in their menu. It would try to move them back into the inventory
			item.bKeepInSlot = true
			item.player = client
				item.functions.EquipUn.OnRun(item)
			item.player = nil
			item.bKeepInSlot = nil
		end
	end

	local function ShouldDrop(item)
		return item.bDropOnDeath != false and !item.noDrop
	end

	-- Moves everything the character has to the corpse, which gets bigger until it all fits
	local function MoveItems(character, inventory)
		local charInventory = character:GetInventory()
		local width, height = charInventory:GetSize()
		local worn = {}

		inventory:SetSize(math.max(width, MIN_WIDTH), height)

		-- worn items are in this list too, but the bags keep what's inside of them
		for _, item in pairs(charInventory:GetItems(true)) do
			if (!ShouldDrop(item)) then continue end

			if (item.invID == charInventory:GetID()) then
				item:Transfer(inventory:GetID(), item.gridX, item.gridY, nil, nil, nil, item:IsRotated())
			else
				worn[#worn + 1] = item
			end
		end

		-- what's worn has no position in the inventory, so it goes where there's space left
		for _, item in ipairs(worn) do
			local x, y, _, bRotated = inventory:FindItemSlot(item, nil, true)

			if (!x) then
				local itemWidth, itemHeight = item:GetSize()

				x, y, bRotated = 1, inventory.h + 1, item:IsRotated()
				inventory:SetSize(math.max(inventory.w, itemWidth), inventory.h + itemHeight)
			end

			item:Transfer(inventory:GetID(), x, y, nil, nil, nil, bRotated)
		end
	end

	function PLUGIN:OnPlayerCorpseCreated(client, entity)
		local character = client:GetCharacter()

		if (!ix.config.Get("dropItemsOnDeath", true) or !character) then
			self:StartDecay(entity)
			return
		end

		client:SetLocalVar("ragdoll", entity:EntIndex())

		-- right now, because the weapons and the ammo in them are gone after this
		for _, item in pairs(character:GetInventory():GetItems(true)) do
			if (item:GetData("equip") and ShouldDrop(item)) then
				self:RemoveEquippableItem(client, item)
			end
		end

		entity.bFilling = true

		ix.inventory.New(0, "corpse", function(inventory)
			-- they keep their items if the corpse is already gone, or if they left before the database was done
			if (!IsValid(entity) or !IsValid(client) or client:GetCharacter() != character) then
				DeleteInventory(inventory)

				if (IsValid(entity)) then
					entity.bFilling = nil
					self:StartDecay(entity)
				end

				return
			end

			self:SetupInventory(entity, inventory)
			MoveItems(character, inventory)

			entity.bFilling = nil

			self:StartDecay(entity)
			self:SaveCorpses()
		end)
	end

	-- A bag on a corpse belongs to nobody, or it would be loaded and deleted together with the character who had it
	function PLUGIN:OnItemTransferred(item, curInv, inventory)
		if (!inventory.vars or !inventory.vars.isCorpse) then return end
		-- radio modules are bags too, but without anything in them
		if (!item.isBag or !item.GetInventory) then return end

		local bag = item:GetInventory()
		if (!bag) then return end

		bag:SetOwner(0)
		bag.owner = nil
	end

	local function CanSearch(client)
		return client:Alive() and client:GetCharacter() and !client:IsRestricted() and !IsValid(client.ixRagdoll)
	end

	function PLUGIN:SearchCorpse(client, corpse)
		local inventory = corpse.ixInventory

		if (!inventory) then return end

		if (ix.storage.InUse(inventory)) then
			client:NotifyLocalized("storageInUse")
			return
		end

		ix.storage.Open(client, inventory, {
			entity = corpse,
			name = L("corpse", client),
			searchText = "@searchingCorpse",
			searchTime = ix.config.Get("corpseSearchTime", 1),
			OnPlayerClose = function()
				if (IsValid(corpse)) then
					self:StartDecay(corpse)
				end
			end
		})

		ix.log.Add(client, "corpseSearch", corpse.ownerName or "someone")
	end

	function PLUGIN:SearchDowned(client, ragdoll, target)
		local function Open()
			local character = target:GetCharacter()

			-- they could have been helped up in the meantime
			if (!CanSearch(client) or !character or !target.kahsDowned or target.ixRagdoll != ragdoll) then return end

			if (ix.storage.InUse(character:GetInventory())) then
				client:NotifyLocalized("storageInUse")
				return
			end

			Schema:SearchPlayer(client, target)
			ix.log.Add(client, "corpseSearch", target:Name())
		end

		local time = ix.config.Get("corpseSearchTime", 1)

		if (time <= 0) then
			Open()
			return
		end

		client:SetAction("@storageSearching", time)
		client:DoStaredAction(ragdoll, function()
			if (IsValid(target)) then
				Open()
			end
		end, time, function()
			if (IsValid(client)) then
				client:SetAction()
			end
		end)
	end

	net.Receive("ixCorpseSearch", function(length, client)
		if ((client.ixNextCorpseSearch or 0) > CurTime() or !CanSearch(client)) then return end

		-- not while they're still searching something
		client.ixNextCorpseSearch = CurTime() + math.max(ix.config.Get("corpseSearchTime", 1), 0.5)

		local entity, target = GetSearchTarget(client)

		if (target) then
			PLUGIN:SearchDowned(client, entity, target)
		elseif (entity) then
			PLUGIN:SearchCorpse(client, entity)
		end
	end)

	function PLUGIN:SaveCorpses()
		-- Before the saved ones are loaded, or once the map is shutting down, this could overwrite them with nothing
		if (!self.bLoaded or ix.shuttingDown) then return end

		local data = {}

		for _, corpse in ipairs(self.corpses) do
			if (!IsValid(corpse) or !corpse.ixInventory) then continue end

			local width, height = corpse.ixInventory:GetSize()
			local bodygroups, bones = {}, {}

			for i = 1, corpse:GetNumBodyGroups() do
				bodygroups[i] = corpse:GetBodygroup(i - 1)
			end

			for i = 1, corpse:GetPhysicsObjectCount() do
				local physObj = corpse:GetPhysicsObjectNum(i - 1)

				bones[i] = {physObj:GetPos(), physObj:GetAngles()}
			end

			data[#data + 1] = {
				pos = corpse:GetPos(),
				angles = corpse:GetAngles(),
				model = corpse:GetModel(),
				skin = corpse:GetSkin(),
				bodygroups = bodygroups,
				bones = bones,
				name = corpse.ownerName,
				inventoryID = corpse.ixInventory:GetID(),
				width = width,
				height = height
			}
		end

		self:SetData(data)
	end

	function PLUGIN:SaveData()
		self:SaveCorpses()
	end

	-- Cleaning up the map removes every corpse and then loads them again, so their items have to stay in the database
	function PLUGIN:PreCleanupMap()
		self:SaveCorpses()

		for _, corpse in ipairs(self.corpses) do
			corpse.ixIsSafe = true
		end
	end

	-- Otherwise the first one to look at the bag would become its owner
	local function RestoreBags(inventory)
		for _, item in pairs(inventory:GetItems(true)) do
			local id = item.isBag and item:GetData("id")

			if (id) then
				ix.inventory.Restore(id, item.invWidth, item.invHeight, function(bag)
					bag.vars.isBag = item.uniqueID
					RestoreBags(bag)
				end)
			end
		end
	end

	function PLUGIN:LoadData()
		for _, info in ipairs(self:GetData({})) do
			local corpse = ents.Create("prop_ragdoll")

			util.PrecacheModel(info.model)

			corpse:SetModel(util.IsValidRagdoll(info.model) and info.model or FALLBACK_MODEL)
			corpse:SetPos(info.pos)
			corpse:SetAngles(info.angles)
			corpse:SetSkin(info.skin or 0)

			for i, bodygroup in ipairs(info.bodygroups) do
				corpse:SetBodygroup(i - 1, bodygroup)
			end

			corpse:Spawn()
			corpse:SetCollisionGroup(COLLISION_GROUP_WEAPON)
			corpse:Activate()

			for i, bone in ipairs(info.bones) do
				local physObj = corpse:GetPhysicsObjectNum(i - 1)

				if (IsValid(physObj)) then
					physObj:SetPos(bone[1])
					physObj:SetAngles(bone[2])
					physObj:Sleep()
				end
			end

			corpse.ownerName = info.name
			corpse.bFilling = true

			self:AddCorpse(corpse)

			ix.inventory.Restore(info.inventoryID, info.width, info.height, function(inventory)
				if (!IsValid(corpse)) then return end

				self:SetupInventory(corpse, inventory)
				RestoreBags(inventory)

				corpse.bFilling = nil
				self:StartDecay(corpse)
			end)
		end

		self.bLoaded = true
	end
else
	-- Wounds can take the sprint key out of the movement, so this looks at the real one
	local function GetSprintKey()
		local key = input.LookupBinding("+speed")

		return key, key and input.GetKeyCode(key)
	end

	local function CanSearch(client)
		return client:Alive() and client:GetCharacter() and !IsValid(Entity(client:GetLocalVar("ragdoll", 0)))
	end

	-- Without the sprint key it's still dragging or examining
	function PLUGIN:PlayerBindPress(client, bind, pressed)
		if (!pressed or !bind:lower():find("+use", 1, true)) then return end

		local _, code = GetSprintKey()

		if (!code or !input.IsButtonDown(code) or !CanSearch(client) or !GetSearchTarget(client)) then return end

		net.Start("ixCorpseSearch")
		net.SendToServer()

		return true
	end

	function PLUGIN:HUDDrawTargetID()
		local client = LocalPlayer()

		if (!CanSearch(client) or vgui.CursorVisible()) then return end

		local entity, target = GetSearchTarget(client)
		local sprint, use = GetSprintKey(), input.LookupBinding("+use")

		if (!entity or !sprint or !use) then return end

		local color = ix.config.Get("color")

		-- above the hint for examining them
		draw.SimpleText(L("corpseSearchHint", sprint:upper(), use:upper()), "ix3D2DMediumFont", ScrW() / 2,
			ScrH() - (target and 108 or 60), Color(color.r, color.g, color.b, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	end
end
