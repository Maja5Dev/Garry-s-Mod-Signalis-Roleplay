
ITEM.name = "Door lock"
ITEM.model = Model("models/signalis_rp/door_lock.mdl")
ITEM.description = "A heavy steel lock with a bar that is bolted across a door. It comes with two keys. Without them, only a welder gets it off again."
ITEM.skin = 0

ITEM.width = 2
ITEM.height = 1

ITEM.weight = 3

function ITEM:GetDescription()
	local lockID = self:GetData("lockID")

	return lockID and self.description .. "\nNumber: " .. lockID or self.description
end

ITEM.functions.Place = {
	name = "Put on door",
	icon = "icon16/lock_add.png",
	OnRun = function(item)
		ix.plugin.Get("maya_door_welding"):PlaceLock(item.player, item)

		-- it's removed once it's on the door
		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and IsValid(item.player)
	end
}
