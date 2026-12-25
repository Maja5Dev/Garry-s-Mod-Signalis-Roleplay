local PLUGIN = PLUGIN

local REPAIR_DEPARTMENTS = {electrical_department = true, maintenance_department = true}
local REPAIR_SOUND = "eternalis/items/interact/switch.wav"

ix.log.AddType("cameraBroken", function(client, name)
	return string.format("%s broke the camera \"%s\".", client:Name(), name)
end)

ix.log.AddType("cameraRepaired", function(client, name)
	return string.format("%s repaired the camera \"%s\".", client:Name(), name)
end)

function PLUGIN:IsCameraOnline(camera)
	return IsValid(camera) and !camera:GetBroken() and self:HasPower(camera) and IsValid(camera.viewEntity)
end

function PLUGIN:WatchCamera(client, camera)
	client.ixCamera = camera
	self:UpdateWatching(client)
end

function PLUGIN:StopWatching(client)
	if (!client.ixWatching) then return end

	client.ixCamera = nil
	client.ixWatching = nil
	client:SetViewEntity(client)
end

-- Players stay on a camera that goes dark, and get the picture back once it works again.
function PLUGIN:UpdateWatching(client)
	if (!client.ixCamera and !client.ixWatching) then return end

	local target = self:IsCameraOnline(client.ixCamera) and client.ixCamera.viewEntity or client

	client.ixWatching = true

	if (client:GetViewEntity() != target) then
		client:SetViewEntity(target)
	end
end

function PLUGIN:UpdateCamera(camera)
	for client in pairs(self.users) do
		if (IsValid(client) and client.ixCamera == camera) then
			self:UpdateWatching(client)
		end
	end

	self:RefreshProgram("cameras")
end

function PLUGIN:CanRepairCamera(client)
	if (client:IsStaff() or !ix.config.Get("cameraRepairRequireJob") or !ix.config.Get("JobsSystemEnabled", true)) then
		return true
	end

	return REPAIR_DEPARTMENTS[self:GetDepartmentOf(client:GetCharacter()) or ""] == true
end

function PLUGIN:RepairCamera(client, camera)
	if (!self:CanRepairCamera(client)) then
		client:NotifyLocalized("cameraCannotRepair")
		return
	end

	local time = ix.config.Get("cameraRepairTime")

	client:SetAction("@cameraRepairing", time)
	client:DoStaredAction(camera, function()
		client:SetAction()

		if (!client:Alive() or !camera:GetBroken()) then return end

		camera:Repair()
		camera:EmitSound(REPAIR_SOUND, 60)
		ix.log.Add(client, "cameraRepaired", camera:GetLabel())
	end, time, function()
		if (IsValid(client)) then
			client:SetAction()
		end
	end, self.cameraRepairDistance)
end

-- Cameras are usually out of reach for the normal use key.
function PLUGIN:KeyPress(client, key)
	if (key != IN_USE or !client:GetCharacter() or !client:Alive() or client:IsRestricted() or client.kahsDowned
	or self.users[client]) then
		return
	end

	local position = client:GetShootPos()
	local camera = util.TraceLine({
		start = position,
		endpos = position + client:GetAimVector() * self.cameraRepairDistance,
		filter = client
	}).Entity

	if (IsValid(camera) and camera:GetClass() == "ix_security_camera" and camera:GetBroken()) then
		self:RepairCamera(client, camera)
	end
end
