local PLUGIN = PLUGIN

PLUGIN.name = "Door Welding"
PLUGIN.author = "Maya"
PLUGIN.description = "Doors can be welded shut with the portable welder, and locks can be put on them. Double doors count as one."

ix.lang.AddTable("english", {
	weldNotClosed = "The door has to be closed.",
	weldAlready = "This door is already welded shut.",
	weldShut = "The door is welded shut.",
	weldProgress = "Welding",
	weldCutting = "Cutting",

	doorLock = "Door Lock",
	doorLockDesc = "A steel lock that is bolted onto the door.",
	doorLockStatusLocked = "Locked",
	doorLockStatusOpen = "Unlocked",
	doorLockNumber = "Number: %s",
	doorLockPlacing = "Attaching the lock...",
	doorLockNoDoor = "You have to look at a door.",
	doorLockHasOne = "There is already a lock on this door.",
	doorLockNoKey = "You don't have the key to this lock.",
	doorLockBlocked = "A lock keeps this door shut.",

	cmdDoorUnseal = "Removes the weld and the lock from the door you are looking at.",
	doorUnsealed = "The door is free again."
})

ix.config.Add("doorWeldTime", 15, "How many seconds it takes to weld a door shut.", nil, {
	data = {min = 1, max = 120},
	category = "Door Welding"
})
ix.config.Add("doorWeldCutTime", 20, "How many seconds it takes to cut a welded door open.", nil, {
	data = {min = 1, max = 120},
	category = "Door Welding"
})
ix.config.Add("doorLockCutTime", 25, "How many seconds it takes to destroy a door lock with a welder.", nil, {
	data = {min = 1, max = 120},
	category = "Door Welding"
})
ix.config.Add("doorLockPlaceTime", 4, "How many seconds it takes to put a lock on a door.", nil, {
	data = {min = 1, max = 60},
	category = "Door Welding"
})

-- The key that fits a lock, keys on the keyring count too
function PLUGIN:FindKey(client, lockID)
	for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
		if (item.uniqueID == "door_lock_key" and item:GetData("lockID") == lockID) then
			return item
		end
	end
end

ix.command.Add("DoorUnseal", {
	description = "@cmdDoorUnseal",
	adminOnly = true,
	OnRun = function(self, client)
		local door = PLUGIN:FindDoor(PLUGIN:GetTrace(client).Entity)

		if (!door) then
			return "@doorLockNoDoor"
		end

		for _, entity in ipairs({door.ixWeld or NULL, door.ixLock or NULL}) do
			if (IsValid(entity)) then
				entity:Remove()
			end
		end

		ix.log.Add(client, "doorUnseal", door)

		return "@doorUnsealed"
	end
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
