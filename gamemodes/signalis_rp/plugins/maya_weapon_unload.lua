local PLUGIN = PLUGIN

PLUGIN.name = "Weapon Unloading"
PLUGIN.author = "Maya"
PLUGIN.description = "Lets players take the rounds out of an equipped weapon and turn them back into ammo items."

local UNLOAD_SOUND = "items/ammo_pickup.wav"

ix.lang.AddTable("english", {
	weaponUnload = "Unload",
	weaponUnloaded = "You have unloaded %d rounds."
})

if (SERVER) then
	ix.log.AddType("weaponUnload", function(client, weapon, rounds, ammo)
		return string.format("%s unloaded %d rounds of %s from %s", client:Name(), rounds, ammo, weapon)
	end)
end

-- The ammo items for a type of ammo, from the smallest to the biggest box
function PLUGIN:GetAmmoItems(ammoName)
	local items = {}

	for _, item in pairs(ix.item.list) do
		if (item.ammo and item.ammoAmount and item.ammo:lower() == ammoName) then
			items[#items + 1] = item
		end
	end

	table.sort(items, function(a, b)
		if (a.ammoAmount == b.ammoAmount) then
			return a.uniqueID < b.uniqueID
		end

		return a.ammoAmount < b.ammoAmount
	end)

	return items
end

-- Returns the weapon, how many rounds are in it and the items they fit in, or nil if it can't be unloaded. Only for
-- equipped weapons, because attachments can change which ammo one uses.
function PLUGIN:GetUnloadInfo(client, item)
	if (!item:GetData("equip") or IsValid(item.entity)) then return end

	local weapon = client:GetWeapon(item.class)
	if (!IsValid(weapon) or weapon:Clip1() < 1) then return end

	-- the rounds would come from nowhere
	if (weapon.ARC9 and GetConVar("arc9_infinite_ammo"):GetBool()) then return end

	if (weapon.GetReloading and weapon:GetReloading()) then return end

	local ammoName = game.GetAmmoName(weapon:GetPrimaryAmmoType())
	if (!ammoName) then return end

	local items = self:GetAmmoItems(ammoName:lower())

	if (#items > 0) then
		return weapon, weapon:Clip1(), items
	end
end

function PLUGIN:UnloadWeapon(client, item)
	local weapon, rounds, items = self:GetUnloadInfo(client, item)
	if (!weapon) then return end

	weapon:SetClip1(0)
	item:SetData("ammo", 0)

	local inventory = client:GetCharacter():GetInventory()
	local left = rounds

	while (left > 0) do
		-- the smallest box that holds everything, or as many of the biggest one as needed
		local box = items[#items]

		for _, v in ipairs(items) do
			if (v.ammoAmount >= left) then
				box = v
				break
			end
		end

		local amount = math.min(left, box.ammoAmount)
		local data = {rounds = amount}

		if (!inventory:Add(box.uniqueID, 1, data)) then
			ix.item.Spawn(box.uniqueID, client:GetItemDropPos(), nil, nil, data)
		end

		left = left - amount
	end

	client:EmitSound(UNLOAD_SOUND, 65)
	client:NotifyLocalized("weaponUnloaded", rounds)
	ix.log.Add(client, "weaponUnload", item:GetName(), rounds, items[1].ammo)
end

local function AddUnload(item)
	if (!item.isWeapon or item.isGrenade) then return end

	item.functions.Unload = {
		name = "weaponUnload",
		icon = "icon16/arrow_undo.png",
		OnRun = function(itemTable)
			PLUGIN:UnloadWeapon(itemTable.player, itemTable)

			return false
		end,
		OnCanRun = function(itemTable)
			local client = itemTable.player

			return IsValid(client) and PLUGIN:GetUnloadInfo(client, itemTable) != nil
		end
	}
end

function PLUGIN:InitializedPlugins()
	for _, item in pairs(ix.item.list) do
		AddUnload(item)
	end
end

-- Items made in game, see the item forge plugin
function PLUGIN:ItemForged(item)
	AddUnload(item)
end
