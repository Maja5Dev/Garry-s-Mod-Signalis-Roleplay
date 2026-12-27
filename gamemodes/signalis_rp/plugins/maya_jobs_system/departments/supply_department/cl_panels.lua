local PLUGIN = PLUGIN

local COLOR_GOOD = Color(80, 150, 80)
local COLOR_BAD = Color(200, 38, 19)
local COLOR_HINT = Color(150, 150, 145)
local LOW = 0.2

-- The windows of the department. The window itself is the electrical department's and the lists are the food department's.
local builders = ix.plugin.Get("electrical_department").panelBuilders
local FOOD = ix.plugin.Get("food_department")

local function GetInfo()
	return GetNetVar("supplyInfo", {})
end

local function Enabled(phrase)
	return function()
		return L(phrase), true
	end
end

local function AddStatus(panel, entity)
	panel:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)
end

local function DescribeContents(contents)
	local names = {}

	for _, info in ipairs(contents) do
		names[#names + 1] = L("supplyUIAmount", info[2], PLUGIN:GetItemName(info[1]))
	end

	return table.concat(names, ", ")
end

local function OrderText(name, minutes)
	return name .. " - " .. (minutes > 0 and L("foodUIMinutes", minutes) or L("supplyUIWaiting"))
end

-- A category picker with everything in that category under it. bFood is whether food pallets are part of it.
local function AddCatalogue(panel, action, phrase, bFood)
	local picker = panel.content:Add("DComboBox")
	picker:Dock(TOP)
	picker:DockMargin(0, 0, 0, 4)
	picker:SetTall(26)
	picker:SetSortItems(false)

	picker.OnSelect = function(_, _, _, category)
		panel.category = category
	end

	for _, category in ipairs(PLUGIN.categories) do
		if (bFood or category.id != "food") then
			picker:AddChoice(category.name, category, !panel.category)
			panel.category = panel.category or category
		end
	end

	FOOD.AddList(panel, function()
		return panel.category
	end, function(category, AddRow)
		for _, entry in ipairs(category.entries) do
			if (!PLUGIN:IsAvailable(entry)) then continue end

			local contents = DescribeContents(PLUGIN:GetContents(entry))
			local row = AddRow()

			panel:AddButton(row, action, entry.id, function()
				return L(phrase), action == "request" or entry.cost <= (GetInfo().left or 0)
			end)

			local name = L("supplyUIEntry", entry.name, ix.currency.Get(entry.cost))

			FOOD.AddRowText(row, entry.bRestricted and L("supplyUIRestricted", name) or name)

			-- The whole list doesn't always fit
			local hint = AddRow()
			hint:SetTooltip(contents)
			FOOD.AddRowText(hint, contents, COLOR_HINT)
		end
	end)
end

function builders.ix_supply_terminal(panel, entity)
	AddStatus(panel, entity)

	panel:AddReading("supplyUIBudget", function()
		local budget = math.max(1, ix.config.Get("supplyDailyBudget"))
		local left = GetInfo().left or 0

		return ix.currency.Get(left), left / budget, left / budget < LOW and COLOR_BAD or COLOR_GOOD
	end)

	panel:AddText(L("supplyUIRequests"))

	FOOD.AddList(panel, function()
		return GetInfo().requests
	end, function(requests, AddRow)
		for _, request in ipairs(requests) do
			local entry = PLUGIN.entries[request[2]]
			local row = AddRow()

			FOOD.AddRowText(row, L("supplyUIRequest", PLUGIN:GetDepartmentName(request[3]) or L("supplyNobody"), entry.name))

			row = AddRow()

			panel:AddButton(row, "deny", request[1], Enabled("supplyUIDeny"))
			panel:AddButton(row, "approve", request[1], function()
				return L("supplyUIOrder"), entry.cost <= (GetInfo().left or 0)
			end)

			FOOD.AddRowText(row, L("supplyUIEntry", request[4], ix.currency.Get(entry.cost)), COLOR_HINT)
		end
	end)

	panel:AddText(L("supplyUIOnTheWay"))

	FOOD.AddList(panel, function()
		return GetInfo().orders
	end, function(orders, AddRow)
		for _, order in ipairs(orders) do
			FOOD.AddRowText(AddRow(), OrderText(PLUGIN.entries[order[1]].name, order[2]))
		end
	end)

	FOOD.AddList(panel, function()
		return GetNetVar("foodOrders")
	end, function(info, AddRow)
		for _, order in ipairs(info.orders) do
			FOOD.AddRowText(AddRow(), OrderText(L("foodPallet_" .. order[1]), order[2]))
		end
	end)

	panel:AddText(L("supplyUICatalogue"))
	AddCatalogue(panel, "order", "supplyUIOrder", true)
end

function builders.ix_supply_request_terminal(panel, entity)
	local department = PLUGIN:GetDepartmentOf(LocalPlayer()) or ""

	AddStatus(panel, entity)
	panel:AddText(L("supplyUIOwnRequests"))

	FOOD.AddList(panel, function()
		return GetInfo().requests
	end, function(requests, AddRow)
		for _, request in ipairs(requests) do
			if (request[3] == department) then
				FOOD.AddRowText(AddRow(), PLUGIN.entries[request[2]].name .. " - " .. L("supplyUIPending"))
			end
		end
	end)

	FOOD.AddList(panel, function()
		return GetInfo().orders
	end, function(orders, AddRow)
		for _, order in ipairs(orders) do
			if (order[3] == department) then
				FOOD.AddRowText(AddRow(), OrderText(PLUGIN.entries[order[1]].name, order[2]))
			end
		end
	end)

	panel:AddText(L("supplyUIRequestHint"))
	AddCatalogue(panel, "request", "supplyUIAsk", false)
end

function builders.ix_supply_crate(panel, entity)
	panel:AddReading("supplyUIFor", function()
		return PLUGIN:GetDepartmentName(entity:GetDepartment()) or L("supplyNobody")
	end)

	FOOD.AddList(panel, function()
		return entity:GetNetVar("contents")
	end, function(contents, AddRow)
		for _, info in ipairs(contents) do
			local row = AddRow()

			panel:AddButton(row, "takeAll", info[1], Enabled("supplyUITakeAll"))
			panel:AddButton(row, "take", info[1], Enabled("supplyUITake"))
			FOOD.AddRowText(row, L("supplyUIAmount", info[2], PLUGIN:GetItemName(info[1])))
		end
	end)

	if (!PLUGIN:IsWorker(LocalPlayer())) then return end

	panel:AddText(L("supplyUIAddress"))

	local picker = panel.content:Add("DComboBox")
	picker:Dock(TOP)
	picker:DockMargin(0, 0, 0, 4)
	picker:SetTall(26)
	picker:AddChoice(L("supplyNobody"), "", entity:GetDepartment() == "")

	for id, department in SortedPairsByMemberValue(SH_DEPARTMENTS, "name") do
		picker:AddChoice(department.name, id, entity:GetDepartment() == id)
	end

	-- Only set now, so that showing the current one doesn't send anything
	picker.OnSelect = function(_, _, _, id)
		panel:Send("address", id)
	end
end
