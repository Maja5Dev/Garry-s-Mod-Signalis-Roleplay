
ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Status Monitor"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "machine"
ENT.powerDemand = 5
ENT.phrase = "maintMonitor"
ENT.modelConfig = "maintenanceMonitorModel"

if (SERVER) then
	-- There is nothing to open, it's only there to look at
	function ENT:Use()
	end
else
	local DRAW_DISTANCE = 1000 * 1000
	local SCALE = 0.1
	local WIDTH, HEIGHT = 700, 380 -- the screen of the model is 70 by 38 units
	local MARGIN = 20
	local ROW_HEIGHT = 30
	local MAX_FAULTS = 6

	local COLOR_TEXT = Color(225, 225, 220)
	local COLOR_DIM = Color(110, 125, 120)
	local COLOR_FINE = Color(90, 220, 130)
	local COLOR_WARNING = Color(240, 160, 50)
	local COLOR_ALERT = Color(225, 50, 35)
	local LEVEL_COLORS = {[0] = COLOR_FINE, COLOR_WARNING, COLOR_ALERT}

	surface.CreateFont("ixStatusMonitor", {font = "Lucida Console", size = 22, weight = 800, extended = true})
	surface.CreateFont("ixStatusMonitorBig", {font = "Lucida Console", size = 32, weight = 800, extended = true})

	function ENT:GetStatus()
		return L(self:GetNetVar("powered", true) and "powerOn" or "powerOff")
	end

	local function DrawValue(index, phrase, value, color)
		local width = (WIDTH - MARGIN * 2) / 4
		local x = MARGIN + width * (index - 1)

		draw.SimpleText(L(phrase), "ixStatusMonitor", x, 74, COLOR_DIM)
		draw.SimpleText(value, "ixStatusMonitorBig", x, 102, color)
	end

	local function DrawBoard()
		local plugin = ix.plugin.Get("maintenance_department")
		local board = GetNetVar("facilityBoard", {supply = 0, demand = 0, faults = {}})
		local bShort = board.supply < board.demand

		draw.SimpleText(L("maintBoardTitle"), "ixStatusMonitorBig", MARGIN, 18, COLOR_TEXT)
		surface.SetDrawColor(COLOR_ALERT)
		surface.DrawRect(MARGIN, 60, WIDTH - MARGIN * 2, 3)

		DrawValue(1, "maintBoardAir", plugin:GetAir() .. "%", LEVEL_COLORS[plugin:GetAirLevel(plugin:GetAir())])
		DrawValue(2, "maintBoardTemperature", plugin:GetTemperature() .. " °C",
			LEVEL_COLORS[plugin:GetColdLevel(plugin:GetTemperature())])
		DrawValue(3, "maintBoardWater", plugin:GetWaterFlow() .. "%",
			!plugin:HasWater() and COLOR_ALERT or plugin:IsWaterCold() and COLOR_WARNING or COLOR_FINE)
		DrawValue(4, "maintBoardPower", board.supply .. "/" .. board.demand, bShort and COLOR_ALERT or COLOR_FINE)

		local y = 158

		if (#board.faults == 0) then
			draw.SimpleText(L("maintBoardFine"), "ixStatusMonitor", MARGIN, y, COLOR_FINE)
			return
		end

		draw.SimpleText(L("maintBoardFaults", #board.faults), "ixStatusMonitor", MARGIN, y,
			CurTime() % 1 < 0.6 and COLOR_ALERT or COLOR_DIM)

		for i = 1, math.min(#board.faults, MAX_FAULTS) do
			local rowY = y + ROW_HEIGHT * i

			if (i == MAX_FAULTS and #board.faults > MAX_FAULTS) then
				draw.SimpleText(L("maintBoardMore", #board.faults - MAX_FAULTS + 1), "ixStatusMonitor", MARGIN, rowY, COLOR_DIM)
				break
			end

			draw.SimpleText(board.faults[i][1], "ixStatusMonitor", MARGIN, rowY, COLOR_TEXT)
			draw.SimpleText(L(board.faults[i][2]), "ixStatusMonitor", WIDTH - MARGIN, rowY, COLOR_WARNING, TEXT_ALIGN_RIGHT)
		end
	end

	function ENT:DrawTranslucent()
		if (!self:GetNetVar("powered", true) or EyePos():DistToSqr(self:GetPos()) > DRAW_DISTANCE) then return end

		-- The top left corner of the screen
		local position = ix.plugin.Get("electrical_department"):GetAttachmentPos(self, "screen")

		if (!position) then return end

		local angles = self:GetAngles()
		angles:RotateAroundAxis(self:GetUp(), 90)
		angles:RotateAroundAxis(self:GetRight(), -90)

		cam.Start3D2D(position + self:GetForward() * 0.1, angles, SCALE)
			DrawBoard()
		cam.End3D2D()
	end
end
