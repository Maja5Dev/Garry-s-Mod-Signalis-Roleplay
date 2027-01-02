local PLUGIN = PLUGIN

for _, fileName in ipairs(file.Find("sound/eternalis/items/interact/*.wav", "GAME")) do
	resource.AddFile("sound/eternalis/items/interact/" .. fileName)
end

-- Post hooks run after the action, so failed takes, drops and meals stay silent.
function PLUGIN:AddItemSounds(item)
	local uniqueID = self.uniqueID

	item.ixSoundHooked = item.ixSoundHooked or {}

	for action in pairs(item.functions) do
		if (!item.ixSoundHooked[action] and self:GetItemSound(item, action)) then
			local oldPostHook = item.postHooks[action]

			item.postHooks[action] = function(itemTable, result, data)
				if (oldPostHook) then
					oldPostHook(itemTable, result, data)
				end

				-- Looked up each time so a Lua refresh uses the reloaded plugin
				ix.plugin.Get(uniqueID):OnItemActionDone(itemTable, action, result)
			end

			item.ixSoundHooked[action] = true
		end
	end
end

function PLUGIN:InitializedPlugins()
	for _, item in pairs(ix.item.list) do
		self:AddItemSounds(item)
	end
end

-- Items made in game, see the item forge plugin
function PLUGIN:ItemForged(item)
	self:AddItemSounds(item)
end

function PLUGIN:OnItemActionDone(item, action, result)
	local client = item.player

	if (!IsValid(client)) then
		return
	end

	if (action == "take" and result != true) then
		return
	elseif (action == "drop" and item.invID != 0) then
		return
	elseif (action == "Eat" or action == "Drink") then
		-- Only fill in for food and drinks that have no eating sound of their own
		if (result == false or item:GetData("eatSound", item.eatSound) != nil) then
			return
		end
	end

	local soundKey = self:GetItemSound(item, action)

	if (soundKey) then
		client:EmitSound("MayaItem." .. soundKey)
	end
end

-- Helix plays a zombie foot slide for every take and drop. Mark the tick so EntityEmitSound can swap it for ours.
function PLUGIN:PlayerInteractItem(client, action, item)
	if (action == "take" or action == "drop") then
		client.ixItemSoundTick = engine.TickCount()
	end
end

function PLUGIN:EntityEmitSound(data)
	local entity = data.Entity

	if (IsValid(entity) and entity:IsPlayer() and entity.ixItemSoundTick == engine.TickCount()
		and data.SoundName:find("npc/zombie/foot_slide", 1, true)) then
		return false
	end
end
