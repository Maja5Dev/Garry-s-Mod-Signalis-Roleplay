local PLUGIN = PLUGIN

PLUGIN.name = "Lockpicking"
PLUGIN.author = "Maya"
PLUGIN.description = "Door locks can be picked with the ultrasonic lockpick from the game."

ix.lang.AddTable("english", {
	lockpickNone = "You need an electronic lockpick.",
	lockpickOpen = "The lock turns.",
	lockpickHint = "Every pin has to break exactly on the line. Each switch also moves the teeth next to it.",
	lockpickControls = "Click the switches or use the arrow keys, F pushes the key in and out, right click to stop"
})

ix.config.Add("lockpickingEnabled", true, "Whether door locks can be picked.", nil, {
	category = "Lockpicking"
})

PLUGIN.pins = 4
PLUGIN.steps = 7 -- positions of a switch
PLUGIN.startStep = 3
PLUGIN.insertTime = 0.9 -- seconds that the key needs to be pushed in
PLUGIN.distance = 110

-- A switch moves its own tooth by two and the ones next to it by one. There's only one way to get a certain key out of that
function PLUGIN:GetTooth(switches, i)
	return switches[i] * 2 + (switches[i - 1] or 0) + (switches[i + 1] or 0)
end

function PLUGIN:CanPick(client, lock)
	return ix.config.Get("lockpickingEnabled", true) and IsValid(lock) and lock:GetClass() == "ix_door_lock" and lock:GetLocked()
		and client:Alive() and !client:IsRestricted() and client:GetCharacter() != nil
		and client:EyePos():DistToSqr(lock:WorldSpaceCenter()) <= self.distance * self.distance
		and client:GetCharacter():GetInventory():HasItem("lockpicker") != false
end

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
