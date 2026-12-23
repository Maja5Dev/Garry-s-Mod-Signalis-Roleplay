local PLUGIN = PLUGIN

-- What the buttons do. The electrical department's code checks who presses them and how far away they are.
local ELECTRICAL = ix.plugin.Get("electrical_department")

local SWITCH_SOUND = "buttons/lever7.wav"
local TAKE_SOUND = "eternalis/items/interact/item_put.wav"

ix.log.AddType("supplyRequest", function(client, name)
	return string.format("%s requested %s from Supply.", client:Name(), name)
end)

ix.log.AddType("supplyOrder", function(client, name, cost)
	return string.format("%s ordered %s for %s.", client:Name(), name, ix.currency.Get(cost))
end)

ix.log.AddType("supplyDeny", function(client, name)
	return string.format("%s denied a request for %s.", client:Name(), name)
end)

ix.log.AddType("supplyTake", function(client, amount, name)
	return string.format("%s took %sx %s out of a supply crate.", client:Name(), amount, name)
end)

local function HasPower(client, entity)
	if (!ELECTRICAL:IsPowered(entity)) then
		client:NotifyLocalized("powerNoPower")
		return false
	end

	return true
end

-- Returns whether the order was placed
local function Order(client, entity, entry, department)
	if (entry.bRestricted and !PLUGIN:CanOrderRestricted(client)) then
		client:NotifyLocalized("supplyRestricted")
		return false
	end

	local problem = PLUGIN:PlaceOrder(entry, department)

	if (problem) then
		client:NotifyLocalized(problem)
		return false
	end

	entity:EmitSound(SWITCH_SOUND, 65)
	client:NotifyLocalized("supplyOrdered", entry.name)
	ix.log.Add(client, "supplyOrder", entry.name, entry.cost)

	return true
end

local terminal = {}

-- Something for the stockroom, that nobody asked for
function terminal.order(client, entity, value)
	local entry = PLUGIN.entries[value]

	if (entry and HasPower(client, entity)) then
		Order(client, entity, entry, "")
	end
end

function terminal.approve(client, entity, value)
	local request, index = PLUGIN:FindRequest(tonumber(value))

	if (!request or !HasPower(client, entity)) then return end

	local entry = PLUGIN.entries[request.entry]

	if (Order(client, entity, entry, request.department)) then
		table.remove(PLUGIN.requests, index)
		PLUGIN:SyncInfo()
		PLUGIN:Alert(request.department, "supplyAlertApproved", entry.name)
	end
end

function terminal.deny(client, entity, value)
	local request, index = PLUGIN:FindRequest(tonumber(value))

	if (!request or !HasPower(client, entity)) then return end

	local entry = PLUGIN.entries[request.entry]

	table.remove(PLUGIN.requests, index)
	PLUGIN:SyncInfo()
	PLUGIN:Alert(request.department, "supplyAlertDenied", entry.name)
	ix.log.Add(client, "supplyDeny", entry.name)
end

local requestTerminal = {}

-- The food department asks for its pallets at its own terminal
function requestTerminal.request(client, entity, value)
	local entry = PLUGIN.entries[value]

	if (entry and !entry.pallet and HasPower(client, entity) and PLUGIN:AddRequest(client, entry)) then
		entity:EmitSound(SWITCH_SOUND, 65)
	end
end

local crate = {}

local function Take(client, entity, uniqueID, amount)
	local contents = entity.contents
	local inventory = client:GetCharacter():GetInventory()
	local taken = 0

	for i, info in ipairs(contents) do
		if (info[1] != uniqueID) then continue end

		while (taken < amount and info[2] > 0 and inventory:Add(uniqueID)) do
			info[2] = info[2] - 1
			taken = taken + 1
		end

		if (info[2] <= 0) then
			table.remove(contents, i)
		end

		break
	end

	return taken
end

local function TakeAndUpdate(client, entity, uniqueID, amount)
	local bHas = false

	for _, info in ipairs(entity.contents) do
		bHas = bHas or info[1] == uniqueID
	end

	if (!bHas) then return end -- someone else may have taken the last one

	local taken = Take(client, entity, uniqueID, amount)

	if (taken == 0) then
		client:NotifyLocalized("noFit")
		return
	end

	entity:EmitSound(TAKE_SOUND, 60)
	ix.log.Add(client, "supplyTake", taken, PLUGIN:GetItemName(uniqueID))

	if (#entity.contents == 0) then
		entity:Remove()
	else
		entity:SetContents(entity.contents)
	end
end

function crate.take(client, entity, value)
	TakeAndUpdate(client, entity, value, 1)
end

-- As many as they have room for
function crate.takeAll(client, entity, value)
	TakeAndUpdate(client, entity, value, math.huge)
end

function crate.address(client, entity, value)
	if (value == "" or SH_DEPARTMENTS[value]) then
		entity:SetDepartment(value)
	end
end

for class, actions in pairs({
	ix_supply_terminal = terminal,
	ix_supply_request_terminal = requestTerminal,
	ix_supply_dropoff = {},
	ix_supply_crate = crate
}) do
	ELECTRICAL.actions[class] = actions
end
