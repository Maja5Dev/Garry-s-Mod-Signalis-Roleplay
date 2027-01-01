local PLUGIN = PLUGIN

-- Going through the cameras quickly must not skip any, or the name on the screen wouldn't match the picture
local PROGRAM = {name = "terminalProgramCameras", icon = "cameras", bNoDelay = true}

if (SERVER) then
	function PROGRAM.GetState()
		local cameras = {}

		for _, camera in ipairs(ents.FindByClass("ix_security_camera")) do
			cameras[#cameras + 1] = {
				index = camera:EntIndex(),
				name = camera:GetLabel(),
				zone = camera:GetZone(),
				bOnline = PLUGIN:IsCameraOnline(camera)
			}
		end

		table.sort(cameras, function(a, b)
			if (a.zone != b.zone) then return a.zone < b.zone end
			if (a.name != b.name) then return a.name < b.name end

			return a.index < b.index
		end)

		return {cameras = cameras}
	end

	function PROGRAM.OnEject(terminal)
		for client, other in pairs(PLUGIN.users) do
			if (other == terminal and IsValid(client)) then
				PLUGIN:StopWatching(client)
			end
		end
	end

	PROGRAM.actions = {
		watch = function(_, client, index)
			local camera = Entity(tonumber(index) or -1)

			if (IsValid(camera) and camera:GetClass() == "ix_security_camera") then
				PLUGIN:WatchCamera(client, camera)
			end

			return false
		end
	}
else
	local COLOR_PICTURE_TEXT = Color(255, 255, 255, 190)
	local COLOR_NO_SIGNAL = Color(220, 40, 45)
	local STATIC_TIME = 0.35

	local VIEW = {}

	function VIEW:Init()
		self:SetSize(ScrW(), ScrH())
		self:MakePopup()

		self.cameras = {}
		self.staticEnd = 0

		self.zones = self:Add("Panel")
		self.zones:SetPos(24, 24)

		self.bottom = self:Add("Panel")
		self.bottom:Dock(BOTTOM)
		self.bottom:DockMargin(24, 0, 24, 24)
		self.bottom:SetTall(40)

		PLUGIN:AddTerminalButton(self.bottom, L("terminalBack"), function()
			self:Remove()
		end):Dock(LEFT)

		PLUGIN:AddTerminalButton(self.bottom, ">", function()
			self:Step(1)
		end):Dock(RIGHT)

		PLUGIN:AddTerminalButton(self.bottom, "<", function()
			self:Step(-1)
		end):Dock(RIGHT)
	end

	function VIEW:GetCurrent()
		for i, camera in ipairs(self.cameras) do
			if (camera.index == self.current) then
				return camera, i
			end
		end
	end

	function VIEW:SetCameras(cameras)
		self.cameras = cameras
		self.zones:Clear()

		local width, y = 0, 0
		local lastZone

		-- The list is sorted by zone
		for _, camera in ipairs(cameras) do
			if (camera.zone == lastZone) then continue end

			lastZone = camera.zone

			local button = PLUGIN:AddTerminalButton(self.zones, camera.zone, function()
				self:Watch(camera.index)
			end)

			button:SetPos(0, y)
			width = math.max(width, button:GetWide())
			y = y + button:GetTall() + 4
		end

		self.zones:SetSize(width, y)
	end

	function VIEW:Watch(index)
		self.current = index
		self.staticEnd = RealTime() + STATIC_TIME

		PLUGIN:SendTerminalAction("watch", index)
	end

	function VIEW:Step(direction)
		if (#self.cameras == 0) then return end

		local _, position = self:GetCurrent()

		position = ((position or 1) - 1 + direction) % #self.cameras + 1
		self:Watch(self.cameras[position].index)
	end

	function VIEW:OnKeyCodePressed(key)
		if (key == KEY_LEFT or key == KEY_A) then
			self:Step(-1)
		elseif (key == KEY_RIGHT or key == KEY_D) then
			self:Step(1)
		elseif (key == KEY_BACKSPACE) then
			self:Remove()
		end
	end

	function VIEW:Paint(width, height)
		local camera = self:GetCurrent()
		local viewEntity = LocalPlayer():GetViewEntity()
		local bSignal = IsValid(viewEntity) and viewEntity:GetClass() == "ix_security_camera_view"

		if (!bSignal or !camera) then
			surface.SetDrawColor(0, 0, 0, 255)
			surface.DrawRect(0, 0, width, height)
		end

		if (!bSignal or !camera or self.staticEnd > RealTime()) then
			for _ = 1, 60 do
				local shade = math.random(30, 120)

				surface.SetDrawColor(shade, shade, shade, bSignal and 160 or 60)
				surface.DrawRect(0, math.random(0, height), width, math.random(1, 4))
			end
		end

		PLUGIN:DrawScanlines(width, height, 70)

		if ((!bSignal or !camera) and self.staticEnd < RealTime()) then
			draw.SimpleText(L("cameraNoSignal"), "ixTerminalTitle", width / 2, height / 2, COLOR_NO_SIGNAL,
				TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		draw.SimpleText(camera and PLUGIN:GetUpper(camera.name) or "?", "ixTerminalTitle", width / 2, height - 44,
			COLOR_PICTURE_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		draw.SimpleText(os.date("%H:%M:%S - %d.%m.%Y"), "ixTerminalText", width - 24, 24, COLOR_PICTURE_TEXT,
			TEXT_ALIGN_RIGHT)
	end

	function VIEW:OnRemove()
		PLUGIN:SendTerminalAction("stopWatching")

		if (IsValid(self.window)) then
			self.window:SetVisible(true)
		end
	end

	vgui.Register("ixTerminalCameraView", VIEW, "EditablePanel")

	local function OpenView(window, state, index)
		local view = vgui.Create("ixTerminalCameraView")
		view.window = window
		view:SetCameras(state.cameras)
		view:Watch(index)

		window.overlay = view
		window:SetVisible(false)
	end

	function PROGRAM.Build(panel, state, window)
		local online = 0

		for _, camera in ipairs(state.cameras) do
			online = online + (camera.bOnline and 1 or 0)
		end

		PLUGIN:AddTerminalText(panel, L("cameraCount", online, #state.cameras)):DockMargin(0, 0, 0, 12)

		local list = PLUGIN:AddTerminalList(panel)
		list:Dock(FILL)

		if (#state.cameras == 0) then
			PLUGIN:AddTerminalText(list, L("cameraNone"), PLUGIN.colors.hint)
		end

		local lastZone

		for _, camera in ipairs(state.cameras) do
			if (camera.zone != lastZone) then
				lastZone = camera.zone
				PLUGIN:AddTerminalText(list, camera.zone:utf8upper(), PLUGIN.colors.accent):DockMargin(0, 8, 0, 4)
			end

			local button = PLUGIN:AddTerminalButton(list, camera.name .. (camera.bOnline and "" or "   " .. L("cameraOffline")), function()
				OpenView(window, state, camera.index)
			end)

			button:Dock(TOP)
			button:DockMargin(0, 0, 0, 4)
			button.bLeft = true
			button.icon = camera.bOnline and "cameras" or "warning"
		end
	end

	function PROGRAM.Update(panel, state, window)
		if (IsValid(window.overlay)) then
			window.overlay:SetCameras(state.cameras)
		end

		panel:Clear()
		PROGRAM.Build(panel, state, window)
	end
end

PLUGIN:RegisterProgram("cameras", PROGRAM)
