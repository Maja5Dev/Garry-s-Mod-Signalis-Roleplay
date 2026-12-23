local PLUGIN = PLUGIN

local COLOR_GOOD = Color(80, 150, 80)
local COLOR_BAD = Color(200, 38, 19)
local LOW = 25
local ROW_HEIGHT = 30

-- The windows of the department. The window itself, with the name and the wires, is the electrical department's.
local builders = ix.plugin.Get("electrical_department").panelBuilders

local function Percent(value)
	return math.Round(value) .. "%", value / 100, value < LOW and COLOR_BAD or COLOR_GOOD
end

local function AddStatus(panel, entity)
	panel:AddReading("powerUIStatus", function()
		return entity:GetStatus()
	end)
end

-- A list that is built again whenever GetData returns a different table, which happens every time the server sends one.
-- AddRows gets the table and a function that adds a row to the list.
local function AddList(panel, GetData, AddRows)
	local list = panel.content:Add("Panel")
	list:Dock(TOP)
	list:SetTall(0)

	local function AddRow()
		local row = list:Add("Panel")
		row:Dock(TOP)
		row:DockMargin(0, 0, 0, 4)
		row:SetTall(ROW_HEIGHT - 4)
		list.rows = list.rows + 1

		return row
	end

	list.Think = function(this)
		local data = GetData()

		if (this.data == data) then return end

		this.data = data
		this.rows = 0
		this:Clear()

		if (data) then
			AddRows(data, AddRow)
		end

		this:SetTall(this.rows * ROW_HEIGHT)
	end

	return list
end

PLUGIN.AddList = AddList -- also used by the supply department

local function AddRowText(row, text, color)
	local label = row:Add("DLabel")
	label:Dock(FILL)
	label:SetFont("ixSmallFont")
	label:SetTextColor(color or color_white)
	label:SetText(text)
end

PLUGIN.AddRowText = AddRowText

local function Enabled(phrase)
	return function()
		return L(phrase), true
	end
end

local function StockText(uniqueID, info)
	local text = L("foodUIStock", info[1], PLUGIN:GetItemName(uniqueID))

	if (PLUGIN:GetItemKind(uniqueID) == "dry") then
		return text
	end

	return text .. " - " .. L("foodFreshness", info[2]), info[2] < LOW and COLOR_BAD or color_white
end

function builders.ix_food_terminal(panel, entity)
	local supply = ix.plugin.Get("supply_department")

	-- Whether orders go through Supply, which can change while the window is open
	local function IsRequest(id)
		return supply != nil and supply.entries["pallet_" .. id] != nil and supply:HandlesFood()
	end

	AddStatus(panel, entity)

	panel:AddReading("foodUIOrdersLeft", function()
		if (supply and supply:HandlesFood()) then
			return L("foodUISupply")
		end

		return tostring(GetNetVar("foodOrders", {}).left or ix.config.Get("foodDailyPallets"))
	end)

	for id, pallet in SortedPairs(PLUGIN.pallets) do
		if (!PLUGIN:IsUsedHere(pallet)) then continue end

		local names = {}

		for _, crate in ipairs(pallet.crates) do
			names[#names + 1] = L("foodUIStock", crate[2], PLUGIN:GetItemName(crate[1]))
		end

		panel:AddButton(nil, "order", id, function()
			return L(IsRequest(id) and "foodUIRequest" or "foodUIOrder", L("foodPallet_" .. id)), true
		end)

		panel:AddText(table.concat(names, ", "))
	end

	panel:AddText(L("foodUIOnTheWay"))

	AddList(panel, function()
		return GetNetVar("supplyInfo", {}).requests
	end, function(requests, AddRow)
		for _, request in ipairs(requests) do
			local entry = supply and supply.entries[request[2]]

			if (entry and entry.pallet) then
				AddRowText(AddRow(), L("foodPallet_" .. entry.pallet) .. " - " .. L("supplyUIPending"))
			end
		end
	end)

	AddList(panel, function()
		return GetNetVar("foodOrders")
	end, function(info, AddRow)
		for _, order in ipairs(info.orders) do
			AddRowText(AddRow(), L("foodPallet_" .. order[1]) .. " - "
				.. (order[2] > 0 and L("foodUIMinutes", order[2]) or L("foodUIWaiting")))
		end
	end)
end

function builders.ix_food_pallet(panel, entity)
	AddStatus(panel, entity)

	panel:AddReading("foodUIFreshness", function()
		return Percent(entity:GetFreshness())
	end)

	AddList(panel, function()
		return entity:GetNetVar("crates")
	end, function(crates, AddRow)
		for i, crate in ipairs(crates) do
			local row = AddRow()

			panel:AddButton(row, "unpack", i, Enabled("foodUIUnpack"), true)
			AddRowText(row, L("foodUIStock", crate[2], PLUGIN:GetItemName(crate[1])) .. " - "
				.. L("foodKind_" .. PLUGIN:GetItemKind(crate[1])))
		end
	end)
end

local function BuildStorage(panel, entity)
	AddStatus(panel, entity)

	panel:AddButton(nil, "store", nil, Enabled("foodUIStore"))
	panel:AddText(L("foodUIStoreHint"))

	AddList(panel, function()
		return entity:GetNetVar("stock")
	end, function(stock, AddRow)
		for uniqueID, info in SortedPairs(stock) do
			local row = AddRow()

			panel:AddButton(row, "pack", uniqueID, Enabled("foodUIPack"), true)

			if (entity.storageKind == "kitchen" or PLUGIN.supplies[uniqueID]) then
				panel:AddButton(row, "take", uniqueID, Enabled("foodUITake"))
			end

			AddRowText(row, StockText(uniqueID, info))
		end
	end)

	panel:AddButton(nil, "clean", nil, function()
		return L("foodUIClean", entity:GetRotten()), entity:GetRotten() > 0
	end, true)
end

for _, class in ipairs({"ix_food_shelf", "ix_food_fridge", "ix_food_freezer", "ix_food_kitchen"}) do
	builders[class] = BuildStorage
end

function builders.ix_hydroponic_tray(panel, entity)
	AddStatus(panel, entity)

	panel:AddReading("foodUIGrowth", function()
		return math.floor(entity:GetGrowth()) .. "%", entity:GetGrowth() / 100, COLOR_GOOD
	end)

	panel:AddReading("foodUIWater", function()
		return Percent(entity:GetWater())
	end)

	panel:AddReading("foodUINutrients", function()
		return Percent(entity:GetNutrients())
	end)

	panel:AddReading("foodUIHealth", function()
		return Percent(entity:GetCondition())
	end)

	panel:AddButton(nil, "water", nil, function()
		return L("foodUIWaterPlants"), entity:GetWater() < 100
	end, true)

	panel:AddButton(nil, "feed", nil, function()
		return L("foodUIFeed"), entity:GetNutrients() < 100
	end, true)

	panel:AddButton(nil, "tend", nil, function()
		local problem = PLUGIN.problems[entity:GetProblem()]

		return problem and L("foodTend_" .. problem) or L("foodUINoProblem"), problem != nil and entity:GetCondition() > 0
	end, true)

	panel:AddButton(nil, "harvest", nil, function()
		return L("foodUIHarvest"), entity:GetCrop() != "" and entity:GetGrowth() >= 100 and entity:GetCondition() > 0
	end, true)

	panel:AddButton(nil, "clear", nil, function()
		return L("foodUIClear"), entity:GetCrop() != ""
	end, true)

	panel:AddText(L("foodUISeeds"))

	local inventory = LocalPlayer():GetCharacter():GetInventory()

	for seed in SortedPairs(PLUGIN.crops) do
		local count = inventory:GetItemCount(seed)

		if (count > 0) then
			panel:AddButton(nil, "plant", seed, function()
				return L("foodUIPlant", PLUGIN:GetItemName(seed), count), entity:GetCrop() == ""
			end, true)
		end
	end
end

function builders.ix_ration_packer(panel, entity)
	AddStatus(panel, entity)

	panel:AddReading("foodUIIngredients", function()
		return entity:GetIngredients() .. " / " .. PLUGIN.packerSize, entity:GetIngredients() / PLUGIN.packerSize,
			COLOR_GOOD
	end)

	panel:AddButton(nil, "store", nil, Enabled("foodUIStore"))
	panel:AddText(L("foodUIPackerHint", PLUGIN.packBatch))

	for uniqueID in SortedPairs(PLUGIN.rations) do
		local cost = PLUGIN:GetRationCost(uniqueID)

		panel:AddButton(nil, "make", uniqueID, function()
			return L("foodUIMake", PLUGIN:GetItemName(uniqueID), cost), entity:GetIngredients() >= cost
		end, true)
	end
end

function builders.ix_ration_counter(panel, entity)
	local bWorker = entity:CanOperate(LocalPlayer(), "store")

	AddStatus(panel, entity)

	AddList(panel, function()
		return entity:GetNetVar("stock")
	end, function(stock, AddRow)
		for uniqueID, info in SortedPairs(stock) do
			local row = AddRow()

			panel:AddButton(row, "buy", uniqueID, Enabled("foodUIBuy"))

			if (bWorker) then
				panel:AddButton(row, "pack", uniqueID, Enabled("foodUIPack"), true)
			end

			AddRowText(row, StockText(uniqueID, info))
		end
	end)

	if (!bWorker) then return end

	panel:AddButton(nil, "store", nil, Enabled("foodUIStore"))

	panel:AddButton(nil, "collect", nil, function()
		return L("foodUICollect", ix.currency.Get(entity:GetTill())), entity:GetTill() > 0 and PLUGIN:CanManage(LocalPlayer())
	end)

	if (PLUGIN:CanManage(LocalPlayer())) then
		panel:AddSlider("foodUIPrice", nil, "price", entity:GetPrice(), 200)
	end
end
