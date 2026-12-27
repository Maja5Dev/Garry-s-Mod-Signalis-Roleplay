local PLUGIN = PLUGIN

-- The rules of the reactor and the grid. Nothing in here touches entities, sv_plugin.lua copies the values in and out.

local AMBIENT = 20
local HEATING = 10 -- degrees per second at full reactivity
local COOLING_BASE = 1 / 300 -- share of the heat lost every second without coolant
local COOLING_FLOW = 1 / 75 -- and how much full coolant flow adds to that

local OVERHEAT_WEAR = 0.2 -- condition lost per second above the alarm temperature
local MELT_WEAR = 25

local RECHARGE_SHARE = 0.1 -- an emptied battery stays off until it's this full, or everything would flicker

-- How much of the possible heat and power the reactor makes, from 0 to 1. Used up rods react less, so the control rods
-- have to be moved out as the fuel gets old.
function PLUGIN:GetReactivity(reactor)
	if (!reactor.enabled) then
		return 0
	end

	local fuel = 0

	for i = 1, self.rodSlots do
		if (reactor.fuel[i] > 0) then
			fuel = fuel + 0.6 + 0.4 * reactor.fuel[i] / 100
		end
	end

	return fuel / self.rodSlots * (1 - reactor.controlRods / 100)
end

function PLUGIN:GetEfficiency(temperature)
	if (temperature <= 100) then
		return 0
	elseif (temperature < self.optimalMin) then
		return (temperature - 100) / (self.optimalMin - 100)
	elseif (temperature <= self.optimalMax) then
		return 1
	end

	return math.max(0, 1 - (temperature - self.optimalMax) / 500)
end

-- Moves a reactor forward in time. Returns "scram" or "fuel" if it just shut itself down.
function PLUGIN:StepReactor(reactor, seconds, maxOutput, fuelSeconds)
	local reactivity = self:GetReactivity(reactor)
	local cooling = COOLING_BASE + COOLING_FLOW * reactor.coolant / 100

	reactor.temperature = math.max(AMBIENT, reactor.temperature
		+ (HEATING * reactivity - cooling * (reactor.temperature - AMBIENT)) * seconds)
	reactor.output = maxOutput * reactivity * self:GetEfficiency(reactor.temperature)

	if (!reactor.enabled) then return end

	local bHasFuel = false

	for i = 1, self.rodSlots do
		if (reactor.fuel[i] > 0) then
			local used = fuelSeconds > 0 and 100 * (1 - reactor.controlRods / 100) * seconds / fuelSeconds or 0

			reactor.fuel[i] = math.max(0, reactor.fuel[i] - used)
			bHasFuel = bHasFuel or reactor.fuel[i] > 0
		end
	end

	if (reactor.temperature > self.alarmTemperature) then
		reactor.condition = math.max(0, reactor.condition - OVERHEAT_WEAR * seconds)
	end

	if (reactor.temperature >= self.meltTemperature or reactor.condition <= 0) then
		reactor.condition = math.max(0, reactor.condition - MELT_WEAR)
		reactor.enabled = false
		reactor.output = 0

		return "scram"
	elseif (!bHasFuel) then
		reactor.enabled = false
		reactor.output = 0

		return "fuel"
	end
end

-- Everything that can be reached from a node over working wires and through nodes that conduct.
local function CollectIsland(start, links, visited)
	local island, queue, seen = {}, {start}, {[start] = true}

	while (#queue > 0) do
		local node = table.remove(queue)
		island[#island + 1] = node

		if (node.conducts) then
			visited[node] = true

			for _, other in ipairs(links[node] or {}) do
				if (!seen[other]) then
					seen[other] = true
					queue[#queue + 1] = other
				end
			end
		end
	end

	return island
end

-- The junction box that a machine gets its power from.
local function FindJunction(node, links, bInIsland)
	for _, other in ipairs(links[node] or {}) do
		if (other.kind == "junction" and other.conducts and bInIsland[other]) then
			return other
		end
	end
end

local function SolveIsland(plugin, island, links, seconds)
	local supply, stored = 0, 0
	local bInIsland, loads, batteries = {}, {}, {}

	for _, node in ipairs(island) do
		bInIsland[node] = true
	end

	for _, node in ipairs(island) do
		if (node.kind == "reactor") then
			supply = supply + node.output
		elseif (node.kind == "battery" and node.bWorks) then
			batteries[#batteries + 1] = node
			node.available = node.bRecharging and 0
				or math.min(plugin.batteryDischarge, node.charge * 3600 / seconds)
			stored = stored + node.available
		elseif (node.kind == "junction" and node.conducts) then
			loads[#loads + 1] = {node = node, junction = node}
		elseif (node.kind == "consumer" and !node.powered) then
			loads[#loads + 1] = {node = node, junction = FindJunction(node, links, bInIsland)}
		end
	end

	local total = supply + stored
	local left = total

	-- When there isn't enough for everyone, the boxes with the lowest priority lose their power first. A box always comes
	-- before the machines that depend on it.
	table.sort(loads, function(a, b)
		local priorityA = a.junction and a.junction.priority or 2
		local priorityB = b.junction and b.junction.priority or 2

		if (priorityA != priorityB) then
			return priorityA > priorityB
		end

		local orderA = a.junction and a.junction.order or 0
		local orderB = b.junction and b.junction.order or 0

		if (orderA != orderB) then
			return orderA < orderB
		end

		if ((a.node == a.junction) != (b.node == b.junction)) then
			return a.node == a.junction
		end

		return a.node.order < b.node.order
	end)

	local demand = 0

	for _, load in ipairs(loads) do
		local node, junction = load.node, load.junction

		demand = demand + node.demand

		if (total > 0 and node.demand <= left and (!junction or junction == node or junction.powered)) then
			node.powered = true
			left = left - node.demand

			if (junction) then
				junction.load = junction.load + node.demand
			end
		end
	end

	local used = total - left
	local fromBatteries = math.max(0, used - supply)
	local excess = math.max(0, supply - used)

	for _, battery in ipairs(batteries) do
		local usable = battery.capacity

		if (fromBatteries > 0 and stored > 0) then
			battery.flow = -fromBatteries * battery.available / stored
		elseif (excess > 0) then
			battery.flow = math.min(excess, plugin.batteryCharge, math.max(0, usable - battery.charge) * 3600 / seconds)
			excess = excess - battery.flow
		end

		battery.charge = math.Clamp(battery.charge + battery.flow * seconds / 3600, 0, usable)

		if (battery.charge <= 0.001) then
			battery.charge = 0
			battery.bRecharging = true
		elseif (battery.charge >= usable * RECHARGE_SHARE) then
			battery.bRecharging = false
		end
	end

	-- Power that nobody uses wears out the boxes, so the reactor shouldn't just run at its maximum.
	local bOvervoltage = excess > 50 + used * 0.25

	for _, node in ipairs(island) do
		node.live = node.live or total > 0
		node.bOvervoltage = node.bOvervoltage or bOvervoltage
	end

	return supply, demand
end

-- Works out who gets power. Nodes are tables with a kind (reactor, battery, junction or consumer) and an order, links are
-- pairs of nodes. Fills in powered, live, load, flow and bOvervoltage. Returns the total supply and demand.
function PLUGIN:SolveGrid(nodes, wires, seconds)
	local links, visited = {}, {}
	local supply, demand = 0, 0

	for _, node in ipairs(nodes) do
		node.powered, node.live, node.bOvervoltage = false, false, false
		node.load, node.flow = 0, 0
	end

	for _, wire in ipairs(wires) do
		local a, b = wire[1], wire[2]

		links[a] = links[a] or {}
		links[b] = links[b] or {}
		table.insert(links[a], b)
		table.insert(links[b], a)
	end

	for _, node in ipairs(nodes) do
		if (node.conducts and !visited[node]) then
			local islandSupply, islandDemand = SolveIsland(self, CollectIsland(node, links, visited), links, seconds)

			supply = supply + islandSupply
			demand = demand + islandDemand
		end
	end

	return supply, demand
end
