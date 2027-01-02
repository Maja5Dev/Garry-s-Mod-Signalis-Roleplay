local PLUGIN = PLUGIN

PLUGIN.name = "Item Condition"
PLUGIN.author = "Maya"
PLUGIN.description = "Weapons, armor and tools wear down from use and can be repaired, a bit worse every time."

ix.condition = ix.condition or {}

ix.lang.AddTable("english", {
	conditionTooltip = "Condition: %s%%",
	conditionBroken = "Broken",
	conditionLow = "Your %s is close to breaking.",
	conditionBroke = "Your %s broke.",
	conditionJam = "Your weapon jams!",
	conditionRepair = "Repair",
	conditionRepairing = "Repairing...",
	conditionRepaired = "You repaired your %s to %s%%.",
	conditionNeedMaterials = "You have nothing to repair this with."
})

ix.config.Add("itemConditionEnabled", true, "Whether weapons, armor and tools wear down", nil, {
	category = "Item Condition"
})
ix.config.Add("itemConditionWear", 1, "Multiplier for how fast items wear down", nil, {
	data = {min = 0, max = 5, decimals = 1},
	category = "Item Condition"
})
ix.config.Add("itemConditionJams", true, "Whether guns in bad condition can jam", nil, {
	category = "Item Condition"
})

-- below this, weapons and armor get weaker and guns start to jam
PLUGIN.WORN = 50

-- tools and how much condition one use costs. Other items can set ITEM.hasCondition = false to never wear down
PLUGIN.tools = {
	angle_grinder = 4,
	portable_welder = 4,
	multimeter = 2,
	wrench_socket = 2,
	tweezers = 8,
	can_opener = 3
}

-- weapons that aren't really weapons
local EXCLUDED = {
	cigarette = true,
	rappel_hook = true
}

-- item: what gets used up, amount: condition it gives, limit: it can't get better than this, tool: has to be carried too,
-- time: in seconds, kinds: what it works on (all of them if not set)
PLUGIN.materials = {
	{item = "tape", amount = 12, limit = 50, time = 5},
	{item = "gun_cleaning_kit", amount = 35, limit = 100, time = 8, kinds = {gun = true}},
	{item = "metal_plate", amount = 45, limit = 100, time = 10, tool = "portable_welder"}
}

-- every repair only does this much of what the last one did
local REPAIR_FALLOFF = 0.85

function ix.condition.IsEnabled()
	return ix.config.Get("itemConditionEnabled", true)
end

-- "tool", "armor", "melee", "gun", or nil if it doesn't wear down
function ix.condition.GetKind(item)
	if (item.hasCondition == false or EXCLUDED[item.uniqueID]) then return end

	if (PLUGIN.tools[item.uniqueID]) then
		return "tool"
	end

	local armor = ix.plugin.Get("maya_armor")

	if (armor and armor.armor and armor.armor[item.uniqueID]) then
		return "armor"
	end

	if (item.isWeapon and !item.isGrenade) then
		return item.weaponCategory == "melee" and "melee" or "gun"
	end
end

function ix.condition.Get(item)
	if (!ix.condition.IsEnabled() or !ix.condition.GetKind(item)) then return 100 end

	return item:GetData("condition", 100)
end

function ix.condition.IsBroken(item)
	return ix.condition.Get(item) <= 0
end

-- 1 until it's worn, then down to 0 when it's broken
function ix.condition.GetFraction(item)
	return math.min(ix.condition.Get(item) / PLUGIN.WORN, 1)
end

-- like HasItem, but skips the broken ones
function ix.condition.FindItem(inventory, uniqueID)
	for _, item in pairs(inventory:GetItems()) do
		if (item.uniqueID == uniqueID and !ix.condition.IsBroken(item)) then
			return item
		end
	end

	return false
end

local function GetMaterialItem(client, item, material)
	if (material.kinds and !material.kinds[ix.condition.GetKind(item)]) then return end
	if (ix.condition.Get(item) >= material.limit) then return end

	local inventory = client:GetCharacter():GetInventory()

	if (material.tool) then
		local bFound = false

		-- a welder can't weld itself
		for _, v in pairs(inventory:GetItems()) do
			if (v.uniqueID == material.tool and v.id != item.id and !ix.condition.IsBroken(v)) then
				bFound = v
				break
			end
		end

		if (!bFound) then return end

		return inventory:HasItem(material.item) or nil, bFound
	end

	return inventory:HasItem(material.item) or nil
end

local function AddRepairFunction(item)
	item.functions.Repair = {
		name = "conditionRepair",
		icon = "icon16/wrench.png",
		isMulti = true,
		multiOptions = function(itemTable, client)
			local options = {}

			for index, material in ipairs(PLUGIN.materials) do
				if (GetMaterialItem(client, itemTable, material)) then
					options[#options + 1] = {name = ix.item.list[material.item].name, data = {material = index}}
				end
			end

			return options
		end,
		OnRun = function(itemTable, data)
			local client = itemTable.player
			local material = istable(data) and PLUGIN.materials[data.material]

			-- clicking the menu itself sends no material
			if (!material or !GetMaterialItem(client, itemTable, material)) then
				client:NotifyLocalized("conditionNeedMaterials")
				return false
			end

			local character, inventoryID = client:GetCharacter(), itemTable.invID

			client:SetAction("@conditionRepairing", material.time, function()
				-- a lot can happen in the meantime
				if (!client:Alive() or IsValid(client.ixRagdoll) or client:GetCharacter() != character
					or !ix.item.instances[itemTable.id] or itemTable.invID != inventoryID) then
					return
				end

				local used, tool = GetMaterialItem(client, itemTable, material)
				if (!used) then return end

				PLUGIN:Repair(client, itemTable, material, used, tool)
			end)

			return false
		end,
		OnCanRun = function(itemTable)
			return !IsValid(itemTable.entity) and IsValid(itemTable.player) and ix.condition.Get(itemTable) < 100
		end
	}
end

-- broken things can't be equipped, the originals are kept so a Lua refresh doesn't wrap the wrapper
local function WrapEquip(item)
	local equip = item.functions.Equip
	if (!equip) then return end

	equip.ixConditionOnCanRun = equip.ixConditionOnCanRun or equip.OnCanRun

	equip.OnCanRun = function(itemTable, data)
		if (ix.condition.IsBroken(itemTable) and ix.condition.GetKind(itemTable) != "armor") then return false end

		return !equip.ixConditionOnCanRun or equip.ixConditionOnCanRun(itemTable, data)
	end
end

local function GetColor(condition)
	return HSVToColor(condition * 1.2, 0.75, 0.85)
end

-- a thin bar at the bottom of the icon, once it's not perfect anymore
local function WrapPaint(item)
	item.ixConditionPaintOver = item.ixConditionPaintOver or item.PaintOver or function() end

	item.PaintOver = function(panel, itemTable, w, h)
		item.ixConditionPaintOver(panel, itemTable, w, h)

		local condition = ix.condition.Get(itemTable)
		if (condition >= 100) then return end

		surface.SetDrawColor(0, 0, 0, 180)
		surface.DrawRect(4, h - 7, w - 8, 3)
		surface.SetDrawColor(GetColor(condition))
		surface.DrawRect(4, h - 7, (w - 8) * condition / 100, 3)
	end
end

local function SetupItem(item)
	if (!ix.condition.GetKind(item)) then return end

	AddRepairFunction(item)
	WrapEquip(item)

	if (CLIENT) then
		WrapPaint(item)
	end
end

function PLUGIN:InitializedPlugins()
	-- other plugins still make items in this hook
	timer.Simple(0, function()
		for _, item in pairs(ix.item.list) do
			SetupItem(item)
		end
	end)
end

-- Items made in game, see the item forge plugin
function PLUGIN:ItemForged(item)
	SetupItem(item)
end

if (CLIENT) then
	function PLUGIN:PopulateItemTooltip(tooltip, item)
		if (!ix.condition.IsEnabled() or !ix.condition.GetKind(item)) then return end

		local condition = ix.condition.Get(item)
		local row = tooltip:AddRow("condition")

		row:SetText(condition <= 0 and L("conditionBroken") or L("conditionTooltip", condition))
		row:SetTextColor(GetColor(condition))
		row:SizeToContents()
	end

	return
end

function PLUGIN:Repair(client, item, material, used, tool)
	local repairs = item:GetData("repairs", 0)
	local amount = math.max(math.Round(material.amount * REPAIR_FALLOFF ^ repairs), 5)
	local condition = math.min(ix.condition.Get(item) + amount, material.limit)

	if (used.UseUp) then
		used:UseUp()
	else
		used:Remove()
	end

	if (tool) then
		ix.condition.WearTool(tool)
	end

	item:SetData("condition", condition)
	item:SetData("repairs", repairs + 1)

	client:EmitSound("eternalis/environment/mechanics/metal/drop.wav", 60)
	client:NotifyLocalized("conditionRepaired", item:GetName(), condition)
end

-- Small amounts are collected on the item first, every SetData is a database query
function ix.condition.Wear(item, amount)
	if (!ix.condition.IsEnabled() or !ix.condition.GetKind(item)) then return end

	item.ixWear = (item.ixWear or 0) + amount * ix.config.Get("itemConditionWear", 1)

	local whole = math.floor(item.ixWear)
	if (whole < 1) then return end

	item.ixWear = item.ixWear - whole

	local old = ix.condition.Get(item)
	if (old <= 0) then return end

	local condition = math.max(old - whole, 0)
	local client = item:GetOwner()

	item:SetData("condition", condition)

	if (!IsValid(client)) then return end

	if (condition <= 0) then
		client:NotifyLocalized("conditionBroke", item:GetName())
		client:EmitSound("physics/metal/metal_box_break1.wav", 60)

		-- not in the middle of a shot. Broken armor stays on, it just doesn't help anymore
		if (item.isWeapon and item:GetData("equip")) then
			timer.Simple(0, function()
				if (IsValid(client) and client:Alive() and ix.item.instances[item.id] and item:GetData("equip")) then
					ix.item.PerformInventoryAction(client, "EquipUn", item.id, item.invID, {})
				end
			end)
		end
	elseif (condition <= 25 and old > 25) then
		client:NotifyLocalized("conditionLow", item:GetName())
	end
end

function ix.condition.WearTool(item)
	ix.condition.Wear(item, PLUGIN.tools[item.uniqueID] or 2)
end

local SHOT_WEAR = 0.15 -- a bit under 700 shots until it breaks
local HIT_WEAR = 0.5
local JAM_BELOW = 40
local JAM_CHANCE = 0.06 -- per shot, right before it breaks

-- Counts shots by the ammo that leaves the magazine, that works for every weapon base.
-- Runs the PlayerFiredShots hook, the panic plugin listens to it too
function PLUGIN:KeyPress(client, key)
	if (key == IN_ATTACK) then
		client.ixLastTrigger = CurTime()
	end
end

timer.Create("ixConditionShots", 0.1, 0, function()
	for _, client in ipairs(player.GetAll()) do
		local weapon = client:Alive() and client:GetActiveWeapon()

		if (!IsValid(weapon)) then
			client.ixShotWeapon = nil
			continue
		end

		if (client:KeyDown(IN_ATTACK)) then
			client.ixLastTrigger = CurTime()
		end

		local clip = weapon:Clip1()

		if (client.ixShotWeapon == weapon) then
			local shots = client.ixShotClip - clip

			-- more at once is someone unloading it
			if (shots > 0 and shots <= 4 and (client.ixLastTrigger or 0) > CurTime() - 0.5) then
				hook.Run("PlayerFiredShots", client, weapon, shots)
			end
		end

		client.ixShotWeapon = weapon
		client.ixShotClip = clip
	end
end)

function PLUGIN:PlayerFiredShots(client, weapon, shots)
	local item = weapon.ixItem
	if (!item or ix.condition.GetKind(item) != "gun") then return end

	ix.condition.Wear(item, SHOT_WEAR * shots)

	local condition = ix.condition.Get(item)

	if (condition <= 0 or condition >= JAM_BELOW or !ix.config.Get("itemConditionJams", true)) then return end

	if (math.random() < (1 - condition / JAM_BELOW) * JAM_CHANCE * shots) then
		weapon:SetNextPrimaryFire(CurTime() + 1.5)
		client:EmitSound("weapons/pistol/pistol_empty.wav", 60)
		client:NotifyLocalized("conditionJam")
	end
end

-- The item behind a hit, nil for grenades, fire and everything else that isn't the weapon itself
local function GetHitItem(dmginfo)
	local attacker, inflictor = dmginfo:GetAttacker(), dmginfo:GetInflictor()
	if (!IsValid(attacker) or !attacker:IsPlayer()) then return end

	local weapon = attacker:GetActiveWeapon()

	if (IsValid(weapon) and (inflictor == weapon or inflictor == attacker)) then
		return weapon.ixItem, weapon
	end
end

function PLUGIN:EntityTakeDamage(entity, dmginfo)
	local item = GetHitItem(dmginfo)

	-- 60% of the damage right before it breaks
	if (item and !entity.kahsStatusDamage and ix.condition.GetKind(item)) then
		dmginfo:ScaleDamage(0.6 + 0.4 * ix.condition.GetFraction(item))
	end
end

function PLUGIN:PostEntityTakeDamage(entity, dmginfo, bTook)
	local item, weapon = GetHitItem(dmginfo)

	-- one swing can hit several things
	if (!item or entity.kahsStatusDamage or ix.condition.GetKind(item) != "melee" or weapon.ixLastHitWear == CurTime()) then return end

	weapon.ixLastHitWear = CurTime()
	ix.condition.Wear(item, HIT_WEAR)
end
