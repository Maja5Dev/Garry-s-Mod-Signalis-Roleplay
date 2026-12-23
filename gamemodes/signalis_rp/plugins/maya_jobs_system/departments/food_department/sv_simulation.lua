local PLUGIN = PLUGIN

-- The rules of spoiling and growing. Nothing in here touches entities, sv_plugin.lua copies the values in and out.
-- A stock is a table of {amount, freshness} by item ID.

local HALF = 0.5
local NO_NUTRIENTS = 0.4 -- how fast plants grow without any
local PROBLEM_DAMAGE = 0.5 -- compared to having no water
local RECOVERY = 1

-- How fast something spoils: 0 is not at all, 1 is as fast as on the floor
function PLUGIN:GetSpoilRate(uniqueID, storage, bPowered)
	local kind = self:GetItemKind(uniqueID)

	if (kind == "dry") then
		return 0
	elseif (storage == "kitchen") then
		return HALF -- only meant for what's about to be cooked
	elseif ((storage == "fridge" or storage == "freezer") and bPowered) then
		local bRight = (kind == "chilled") == (storage == "fridge")

		return bRight and 0 or HALF
	end

	return 1
end

function PLUGIN:Spoil(uniqueID, freshness, storage, bPowered, seconds, spoilSeconds)
	return math.max(0, freshness - 100 * self:GetSpoilRate(uniqueID, storage, bPowered) * seconds / spoilSeconds)
end

-- Returns how many things went bad, which are taken out of the stock
function PLUGIN:StepStock(stock, storage, bPowered, seconds, spoilSeconds)
	local rotten = 0

	for uniqueID, info in pairs(stock) do
		info[2] = self:Spoil(uniqueID, info[2], storage, bPowered, seconds, spoilSeconds)

		if (info[2] <= 0) then
			rotten = rotten + info[1]
			stock[uniqueID] = nil
		end
	end

	return rotten
end

function PLUGIN:GetStockCount(stock)
	local count = 0

	for _, info in pairs(stock) do
		count = count + info[1]
	end

	return count
end

-- Old and new food get mixed, so the freshness is averaged
function PLUGIN:AddToStock(stock, uniqueID, amount, freshness)
	local info = stock[uniqueID] or {0, 0}
	local total = info[1] + amount

	stock[uniqueID] = {total, (info[1] * info[2] + amount * freshness) / total}
end

-- Returns how many were taken and how fresh they are
function PLUGIN:TakeFromStock(stock, uniqueID, amount)
	local info = stock[uniqueID]

	if (!info) then
		return 0, 0
	end

	amount = math.min(amount, info[1])
	info[1] = info[1] - amount

	if (info[1] <= 0) then
		stock[uniqueID] = nil
	end

	return amount, info[2]
end

-- plant is {crop, growth, water, nutrients, health, problem}, times are in seconds. Returns "dead", "dry" or "ripe" when
-- one of those just happened.
function PLUGIN:StepPlant(plant, seconds, times, bPowered, temperature)
	local crop = self.crops[plant.crop]

	if (!crop or plant.health <= 0) then return end

	local bHadWater, bWasRipe = plant.water > 0, plant.growth >= 100

	plant.water = math.max(0, plant.water - 100 * seconds / times.water)
	plant.nutrients = math.max(0, plant.nutrients - 100 * seconds / times.nutrients)

	local damage = 0

	if (plant.water <= 0) then
		damage = damage + 1
	end

	if (temperature < self.plantFreezing) then
		damage = damage + 1
	end

	if (plant.problem != 0) then
		damage = damage + PROBLEM_DAMAGE
	end

	plant.health = math.Clamp(plant.health - (damage > 0 and damage or -RECOVERY) * 100 * seconds / times.death, 0, 100)

	if (plant.health <= 0) then
		return "dead"
	end

	if (plant.water > 0 and plant.problem == 0 and bPowered and temperature >= self.plantCold) then
		local speed = plant.nutrients > 0 and 1 or NO_NUTRIENTS

		plant.growth = math.min(100, plant.growth + 100 * speed * seconds / (times.grow * crop.time))
	end

	if (bHadWater and plant.water <= 0) then
		return "dry"
	elseif (!bWasRipe and plant.growth >= 100) then
		return "ripe"
	end
end

-- Neglected plants give as little as half of what healthy ones do
function PLUGIN:GetHarvest(plant)
	return math.max(1, math.Round(self.crops[plant.crop].amount * (0.5 + 0.5 * plant.health / 100)))
end
