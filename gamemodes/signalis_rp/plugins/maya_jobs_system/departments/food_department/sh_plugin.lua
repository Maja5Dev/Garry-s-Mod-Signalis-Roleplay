local PLUGIN = PLUGIN

PLUGIN.name = "Food department"
PLUGIN.author = "Maya"
PLUGIN.description = "Feeds the facility, either with pallets of food from outside or with plants that are grown on site."

PLUGIN.department = "food_department"

-- The entities are saved, wired up and opened by the electrical department's code, see ix_food_base.

-- What the department and its jobs are called in each kind of facility
PLUGIN.titles = {
	food = {
		department = "Food Department",
		food_department_manager = "Food Department Manager",
		food_worker = "Food Stocker"
	},
	hydroponics = {
		department = "Hydroponics Department",
		food_department_manager = "Hydroponics Department Manager",
		food_worker = "Botanist"
	}
}

PLUGIN.crateSize = 10 -- the most of one thing that gets packed into a crate from storage
PLUGIN.canSize = 200 -- a full watering can is enough for two dry trays
PLUGIN.packerSize = 600 -- how much food value fits in a ration packer
PLUGIN.packBatch = 5 -- rations made at once

PLUGIN.problems = {"pests", "overgrown", "clogged"} -- saved by number, so new ones go at the end
PLUGIN.plantCold = 10 -- plants stop growing below this temperature
PLUGIN.plantFreezing = 0 -- and die below this one

function PLUGIN:IsHydroponics()
	return ix.config.Get("HydroponicsDepartment", false)
end

function PLUGIN:ApplyTitles(bHydroponics)
	local titles = self.titles[bHydroponics and "hydroponics" or "food"]
	local department = SH_DEPARTMENTS[self.department]

	department.name = titles.department

	for id, job in pairs(department.jobs) do
		job.title = titles[id] or job.title
	end
end

function PLUGIN:InitializedConfig()
	self:ApplyTitles(self:IsHydroponics())
end

-- Some entities only make sense in one kind of facility
function PLUGIN:IsUsedHere(entity)
	return !entity.variant or (entity.variant == "hydroponics") == self:IsHydroponics()
end

function PLUGIN:IsWorker(client)
	local character = client:GetCharacter()

	if (!character) then
		return false
	end

	if (client:IsStaff() or !ix.config.Get("foodRequireJob") or !ix.config.Get("JobsSystemEnabled", true)) then
		return true
	end

	return ix.plugin.Get("electrical_department"):GetDepartment(character) == self.department
end

function PLUGIN:IsManager(client)
	local character = client:GetCharacter()
	local job = character and ix.plugin.Get("maya_jobs_system"):GetJob(character)

	return job != nil and job.department == self.department and job.manager_of_department == true
end

-- Orders and money are the manager's business. While there is no manager around the other workers fill in.
function PLUGIN:CanManage(client)
	if (!self:IsWorker(client)) then
		return false
	end

	if (client:IsStaff() or self:IsManager(client) or !ix.config.Get("foodRequireJob")
	or !ix.config.Get("JobsSystemEnabled", true)) then
		return true
	end

	for _, other in ipairs(player.GetAll()) do
		if (self:IsManager(other)) then
			return false
		end
	end

	return true
end

function PLUGIN:GetTemperature()
	local maintenance = ix.plugin.Get("maintenance_department")

	return maintenance and maintenance:GetTemperature() or 21
end

function PLUGIN:GetItemName(uniqueID)
	local item = ix.item.list[uniqueID]

	return item and item.name or uniqueID
end

-- How much food something is worth in a ration packer. Rations can't be made into rations again.
function PLUGIN:GetFoodValue(uniqueID)
	local item = ix.item.list[uniqueID]

	if (!item or item.base != "base_food" or self.rations[uniqueID]) then
		return 0
	end

	return math.max(0, -(item.addHunger or 0))
end

-- A ration takes as much food as it gives back
function PLUGIN:GetRationCost(uniqueID)
	return math.max(1, -ix.item.list[uniqueID].addHunger)
end

ix.config.Add("HydroponicsDepartment", false, "Whether this facility grows its own food in a Hydroponics Department, rather than getting it delivered to a Food Department.", function(_, bHydroponics)
	PLUGIN:ApplyTitles(bHydroponics)
end, {
	category = "Jobs System"
})

local CATEGORY = "Food Department"

ix.config.Add("foodRequireJob", true, "Whether only this department and staff can work with its storage, deliveries and plants.", nil, {
	category = CATEGORY
})

ix.config.Add("foodMinWorkers", 1, "While fewer workers of this department than this are online food doesn't spoil and plants stand still.", nil, {
	data = {min = 0, max = 20},
	category = CATEGORY
})

ix.config.Add("foodDailyPallets", 6, "How many pallets can be ordered every real day.", nil, {
	data = {min = 0, max = 100},
	category = CATEGORY
})

ix.config.Add("foodDeliveryTime", 15, "How many minutes a delivery takes to arrive.", nil, {
	data = {min = 0, max = 1440},
	category = CATEGORY
})

ix.config.Add("foodSpoilTime", 60, "How many minutes chilled and frozen food lasts when it isn't kept cold.", nil, {
	data = {min = 1, max = 1440},
	category = CATEGORY
})

ix.config.Add("foodRationPrice", 25, "What a ration costs at newly placed ration counters.", nil, {
	data = {min = 0, max = 200},
	category = CATEGORY
})

for key, info in pairs({
	hydroponicsGrowTime = {45, "How many minutes plants take to grow, if they are looked after. Some take longer than others."},
	hydroponicsWaterTime = {40, "How many minutes a full tray of water lasts."},
	hydroponicsNutrientTime = {120, "How many minutes a dose of nutrients lasts."},
	hydroponicsDeathTime = {20, "How many minutes plants survive without water or in freezing cold."}
}) do
	ix.config.Add(key, info[1], info[2], nil, {
		data = {min = 1, max = 1440},
		category = CATEGORY
	})
end

ix.config.Add("hydroponicsProblemTime", 8, "How many minutes apart plants get pests and other problems on average, for the whole facility. 0 turns it off.", nil, {
	data = {min = 0, max = 600},
	category = CATEGORY
})

for key, info in pairs({
	foodShelfSize = {120, "a pantry shelf"},
	foodFridgeSize = {100, "a refrigerator"},
	foodFreezerSize = {80, "a freezer"},
	foodKitchenSize = {40, "a kitchen counter"},
	foodCounterSize = {60, "a ration counter"}
}) do
	ix.config.Add(key, info[1], "How many items fit in " .. info[2] .. ".", nil, {
		data = {min = 1, max = 2000},
		category = CATEGORY
	})
end

-- Models are only used for newly spawned entities.
for key, info in pairs({
	foodTerminalModel = {"models/pult/sig_pult.mdl", "order terminals"},
	foodDropoffModel = {"models/hunter/plates/plate2x2.mdl", "delivery points"},
	foodPalletModel = {"models/props_junk/wood_pallet001a.mdl", "pallets"},
	foodCrateModel = {"models/props_junk/cardboard_box003a.mdl", "food crates"},
	foodShelfModel = {"models/props_wasteland/controlroom_storagecloset001a.mdl", "pantry shelves"},
	foodFridgeModel = {"models/props_c17/furniturefridge001a.mdl", "refrigerators"},
	foodFreezerModel = {"models/props_wasteland/kitchen_fridge001a.mdl", "freezers"},
	foodKitchenModel = {"models/props_wasteland/kitchen_counter001b.mdl", "kitchen counters"},
	foodTrayModel = {"models/props_interiors/bathtub01a.mdl", "hydroponic trays"},
	foodPackerModel = {"models/props_wasteland/kitchen_stove002a.mdl", "ration packers"},
	foodCounterModel = {"models/props_c17/cashregister01a.mdl", "ration counters"}
}) do
	ix.config.Add(key, info[1], "The model of newly spawned " .. info[2] .. ".", nil, {
		category = CATEGORY
	})
end

ix.util.Include("sh_catalogue.lua")
ix.util.Include("sv_simulation.lua")
ix.util.Include("sv_plugin.lua")
ix.util.Include("sv_actions.lua")
ix.util.Include("cl_panels.lua")
