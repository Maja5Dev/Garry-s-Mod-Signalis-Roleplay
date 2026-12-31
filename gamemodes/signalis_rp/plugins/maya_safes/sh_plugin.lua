local PLUGIN = PLUGIN

PLUGIN.name = "Safes"
PLUGIN.author = "Maya"
PLUGIN.description = "Safes that store items behind a combination dial that is turned by hand."

-- How many numbers are on the dial, and how many of them make up a combination. The numbers start at 0.
PLUGIN.dialNumbers = 40
PLUGIN.combinationLength = 3

PLUGIN.inventoryWidth = 4
PLUGIN.inventoryHeight = 3

-- A plain cube that comes with Garry's Mod. The door and dial are drawn onto it, other models are left as they are.
PLUGIN.defaultModel = "models/hunter/blocks/cube05x05x05.mdl"
PLUGIN.defaultMaterial = "models/signalis_rp/machines/safe"

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")

ix.inventory.Register("safe", PLUGIN.inventoryWidth, PLUGIN.inventoryHeight)

ix.lang.AddTable("english", {
	safe = "Safe",
	safeDesc = "A steel safe with a combination dial.",
	safeStatusLocked = "Locked",
	safeStatusUnset = "No combination set",

	safeHintLocked = "Dial the combination, then turn the handle.",
	safeHintUnset = "Nobody has set a combination. Anyone can open this safe.",
	safeHintSetting = "Dial the new combination, then save it. Remember it!",
	safeHintControls = "Drag or scroll to turn. Press the middle of the dial or Space to enter a number.",

	safeOpen = "Turn the Handle",
	safeChange = "Change Combination",
	safeSet = "Set a Combination",
	safeSave = "Save Combination",
	safeRemove = "Remove Combination",
	safeClear = "Clear Numbers",

	safeTooFar = "You are too far from the safe.",
	safeWrong = "The handle doesn't budge.",
	safeJammed = "The lock is stuck after too many wrong tries. Wait %s.",
	safeCannotSet = "You can't set the combination of this safe right now.",
	safeCombinationSet = "The combination is now %s.",
	safeCombinationRemoved = "The safe no longer has a combination.",
	safeReset = "You have removed the combination of this safe."
})

ix.config.Add("safeMaxAttempts", 5, "How many wrong combinations someone can try on a safe before it stops letting them try.", nil, {
	data = {min = 1, max = 50},
	category = "Safes"
})

ix.config.Add("safeJamTime", 120, "How many seconds someone has to wait after too many wrong combinations.", nil, {
	data = {min = 0, max = 3600},
	category = "Safes"
})

ix.config.Add("safeModel", PLUGIN.defaultModel, "The model of newly spawned safes. The door and dial are only drawn on the default one.", nil, {
	category = "Safes"
})

-- For players who forget their combination.
properties.Add("safe_reset", {
	MenuLabel = "Remove Combination",
	Order = 400,
	MenuIcon = "icon16/lock_open.png",

	Filter = function(self, entity, client)
		return IsValid(entity) and entity:GetClass() == "ix_safe" and entity:GetHasCombination()
			and gamemode.Call("CanProperty", client, "safe_reset", entity) != false
	end,

	Action = function(self, entity)
		self:MsgStart()
			net.WriteEntity(entity)
		self:MsgEnd()
	end,

	Receive = function(self, length, client)
		local entity = net.ReadEntity()

		if (!self:Filter(entity, client)) then return end

		PLUGIN:SetCombination(entity, nil)
		client:NotifyLocalized("safeReset")
		ix.log.Add(client, "safeReset", entity.inventoryID)
	end
})
