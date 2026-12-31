ITEM.name = "Neural dampener"
ITEM.model = Model("models/eternalis/items/medical/syringe.mdl")
ITEM.description = "A sealed ampoule injector for Replikas. It quiets the neural pattern for a while, so that nothing else can write itself into it."
ITEM.category = "Medical"
ITEM.width = 1
ITEM.height = 1
ITEM.weight = 0.1
ITEM.price = 120

local USE_TIME = 3

local function canUse(target)
	local plugin = ix.plugin.Get("maya_corruption")

	return plugin and plugin:CanCorrupt(target)
end

local function use(item, target)
	-- they could have dropped it in the meantime
	if (!ix.item.instances[item.id]) then return end

	ix.plugin.Get("maya_corruption"):UseDampener(target)
	item:Remove()
end

ITEM.functions.Use = {
	name = "Inject yourself",
	icon = "icon16/pill.png",
	OnRun = function(item)
		local client = item.player

		if (!canUse(client)) then
			client:NotifyLocalized("corruptionNoEffect")
			return false
		end

		local inventoryID = item.invID

		client:SetAction("@corruptionInjecting", USE_TIME, function()
			if (client:Alive() and item.invID == inventoryID) then
				use(item, client)
			end
		end)

		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity)
	end
}

ITEM.functions.Inject = {
	name = "Inject someone",
	icon = "icon16/user_add.png",
	OnRun = function(item)
		local client = item.player
		local target = client:GetEyeTrace().Entity
		target = IsValid(target) and (target:IsPlayer() and target or target:GetNetVar("player")) or nil

		if (!IsValid(target) or !target:IsPlayer() or !target:Alive() or target:GetPos():DistToSqr(client:GetPos()) > 96 * 96) then
			client:NotifyLocalized("plyNotValid")
			return false
		end

		if (!canUse(target)) then
			client:NotifyLocalized("corruptionNoEffect")
			return false
		end

		local inventoryID = item.invID

		client:SetAction("@corruptionInjecting", USE_TIME)
		client:DoStaredAction(client:GetEyeTrace().Entity, function()
			if (IsValid(target) and target:Alive() and item.invID == inventoryID) then
				use(item, target)
			end
		end, USE_TIME, function()
			client:SetAction()
		end)

		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity)
	end
}
