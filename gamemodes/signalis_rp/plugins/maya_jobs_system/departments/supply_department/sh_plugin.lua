local PLUGIN = PLUGIN

PLUGIN.name = "Supply department"
PLUGIN.author = "Maya"
PLUGIN.description = "Orders everything the facility needs from outside and hands it to the departments that asked for it."

PLUGIN.department = "supply_department"

-- The entities are saved, wired up and opened by the electrical department's code, see ix_supply_base. Food arrives on the
-- food department's pallets.

PLUGIN.maxRequests = 10 -- how many requests of one department can be open at once

local function IsJobRequired()
	return ix.config.Get("supplyRequireJob") and ix.config.Get("JobsSystemEnabled", true)
end

-- The department someone works for, or nothing
function PLUGIN:GetDepartmentOf(client)
	local character = client:GetCharacter()

	return character and ix.plugin.Get("electrical_department"):GetDepartment(character)
end

function PLUGIN:IsWorker(client)
	if (!client:GetCharacter()) then
		return false
	end

	return client:IsStaff() or !IsJobRequired() or self:GetDepartmentOf(client) == self.department
end

function PLUGIN:IsManager(client)
	local character = client:GetCharacter()
	local job = character and ix.plugin.Get("maya_jobs_system"):GetJob(character)

	return job != nil and job.department == self.department and job.manager_of_department == true
end

-- Restricted goods are up to the Head of Supply. While there is none around the other workers fill in.
function PLUGIN:CanOrderRestricted(client)
	if (!self:IsWorker(client)) then
		return false
	end

	if (client:IsStaff() or self:IsManager(client) or !IsJobRequired()) then
		return true
	end

	for _, other in ipairs(player.GetAll()) do
		if (self:IsManager(other)) then
			return false
		end
	end

	return true
end

-- Anyone with a job can ask for things
function PLUGIN:CanRequest(client)
	return self:IsWorker(client) or self:GetDepartmentOf(client) != nil
end

function PLUGIN:GetDepartmentName(id)
	local department = SH_DEPARTMENTS[id]

	return department and department.name
end

-- Food pallets are different in facilities with a Hydroponics Department
function PLUGIN:IsAvailable(entry)
	if (!entry.pallet) then
		return true
	end

	local food = ix.plugin.Get("food_department")
	local pallet = food and food.pallets[entry.pallet]

	return pallet != nil and food:IsUsedHere(pallet)
end

-- What is in a crate or pallet, as a list of {item ID, amount}
function PLUGIN:GetContents(entry)
	return entry.items or ix.plugin.Get("food_department").pallets[entry.pallet].crates
end

function PLUGIN:GetItemName(uniqueID)
	local item = ix.item.list[uniqueID]

	return item and item.name or uniqueID
end

-- Whether the food department has to ask Supply for its deliveries. The server decides, clients are told with the rest.
function PLUGIN:HandlesFood()
	if (CLIENT) then
		return GetNetVar("supplyInfo", {}).bFood == true
	end

	return ix.config.Get("supplyHandlesFood") and #ents.FindByClass("ix_supply_terminal") > 0 and self:HasWorkers()
end

local CATEGORY = "Supply Department"

ix.config.Add("supplyRequireJob", true, "Whether only the Supply Department and staff can place orders and open crates that aren't meant for another department.", nil, {
	category = CATEGORY
})

ix.config.Add("supplyHandlesFood", true, "Whether the food department has to request its deliveries from Supply. It still orders by itself while nobody from Supply is online or there is no supply terminal.", nil, {
	category = CATEGORY
})

ix.config.Add("supplyDailyBudget", 2500, "How much Supply can spend every real day. This isn't taken from anyone's money.", nil, {
	data = {min = 0, max = 100000},
	category = CATEGORY
})

ix.config.Add("supplyDeliveryTime", 10, "How many minutes a supply crate takes to arrive. Food pallets have their own setting.", nil, {
	data = {min = 0, max = 1440},
	category = CATEGORY
})

-- Models are only used for newly spawned entities.
for key, info in pairs({
	supplyTerminalModel = {"models/pult/sig_bigpult.mdl", "supply terminals"},
	supplyRequestModel = {"models/pult/sig_pult.mdl", "request terminals"},
	supplyDropoffModel = {"models/signalis_rp/delivery_point.mdl", "supply delivery points"},
	supplyCrateModel = {"models/signalis_rp/supply_crate.mdl", "supply crates"}
}) do
	ix.config.Add(key, info[1], "The model of newly spawned " .. info[2] .. ".", nil, {
		category = CATEGORY
	})
end

ix.util.Include("sh_catalogue.lua")
ix.util.Include("sv_plugin.lua")
ix.util.Include("sv_actions.lua")
ix.util.Include("cl_panels.lua")
