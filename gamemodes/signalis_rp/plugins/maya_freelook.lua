local PLUGIN = PLUGIN

PLUGIN.name = "Freelook"
PLUGIN.author = "Maya"
PLUGIN.description = "Hold the walk key (ALT) to look left and right without turning your body."

ix.config.Add("freelookAngle", 60, "How many degrees players can look to each side while holding the walk key (ALT). 0 turns it off.", nil, {
	data = {min = 0, max = 90},
	category = "characters"
})

if (SERVER) then
	util.AddNetworkString("ixFreelook")

	-- so others can see the head turn
	net.Receive("ixFreelook", function(length, client)
		local limit = ix.config.Get("freelookAngle", 60)

		client:SetNW2Int("ixFreelook", math.Clamp(net.ReadInt(8), -limit, limit))
	end)

	return
end

-- also used by the third person plugin of Helix
ix.freelook = ix.freelook or {}

local RETURN_SPEED = 10
local HEAD_SPEED = 12 -- smooths out the heads of others, their angles only arrive a few times a second
local HEAD_LIMIT = 75
local SEND_DELAY = 0.1

local offset = 0 -- positive is left, same as yaw
local bWalkHeld = false -- remembered here, because the key is taken out of the command while running
local lastSent = 0
local nextSend = 0

local function IsThirdPerson(client)
	return client.CanOverrideView and client:CanOverrideView() or false
end

-- the view can't be turned at all in these, so it's reset right away
local function IsBlocked(client)
	return !client:Alive() or !client:GetCharacter() or client:InVehicle()
		or client:GetMoveType() == MOVETYPE_NOCLIP
		or client:GetViewEntity() != client
		or (client:ShouldDrawLocalPlayer() and !IsThirdPerson(client))
		or IsValid(Entity(client:GetLocalVar("ragdoll", 0)))
		-- rotating an object with the hands turns the body to where the view is
		or client:GetLocalVar("bIsHoldingObject", false)
end

local function IsAiming(client)
	local weapon = client:GetActiveWeapon()
	if (!IsValid(weapon)) then return false end

	-- ARC9 and TFA
	return (weapon.GetSightAmount and weapon:GetSightAmount() > 0)
		or (weapon.GetIronSights and weapon:GetIronSights()) or false
end

-- the walk key pins wires to walls, which needs the body to turn with the view
local function IsCarryingWire()
	local electrical = ix.plugin.Get("electrical_department")

	return electrical != nil and electrical.carriedPoints != nil
end

local function IsFreelooking(client)
	return ix.config.Get("freelookAngle", 60) > 0 and bWalkHeld
		and !vgui.CursorVisible() and !IsBlocked(client) and !IsAiming(client) and !IsCarryingWire()
end

function ix.freelook.IsActive()
	local client = LocalPlayer()

	return IsValid(client) and IsFreelooking(client)
end

function ix.freelook.GetOffset()
	return offset
end

-- the walk key slows you down, so it's ignored while sprinting
function ix.freelook.UpdateCommand(cmd)
	bWalkHeld = cmd:KeyDown(IN_WALK)

	if (bWalkHeld and cmd:KeyDown(IN_SPEED) and ix.freelook.IsActive()) then
		cmd:RemoveKey(IN_WALK)
	end
end

function PLUGIN:CreateMove(cmd)
	-- the third person plugin stops this hook, so it calls it by itself
	if (IsThirdPerson(LocalPlayer())) then return end

	ix.freelook.UpdateCommand(cmd)
end

function PLUGIN:InputMouseApply(cmd, x, y, angles)
	if (!ix.freelook.IsActive()) then return end

	local client = LocalPlayer()

	-- the insane lose control of the camera for a moment, see maya_sanity/cl_camera.lua
	if (client.IsCameraStuck and client:IsCameraStuck()) then return true end

	local limit = ix.config.Get("freelookAngle", 60)

	-- only sideways, looking up and down still works like normal
	if (IsThirdPerson(client)) then
		-- same speed as the third person camera
		offset = math.Clamp(offset - x / 50, -limit, limit)

		if (client.camAng) then
			client.camAng.p = math.Clamp(math.NormalizeAngle(client.camAng.p + y / 50), -85, 85)
		end
	else
		offset = math.Clamp(offset - x * GetConVar("m_yaw"):GetFloat(), -limit, limit)

		cmd:SetViewAngles(Angle(math.Clamp(angles.p + y * GetConVar("m_pitch"):GetFloat(), -89, 89), angles.y, angles.r))
	end

	return true
end

function PLUGIN:Think()
	local client = LocalPlayer()
	if (!IsValid(client)) then return end

	if (offset != 0) then
		if (IsBlocked(client)) then
			offset = 0
		elseif (!IsFreelooking(client)) then
			offset = Lerp(1 - math.exp(-RETURN_SPEED * FrameTime()), offset, 0)

			if (math.abs(offset) < 0.05) then
				offset = 0
			end
		end
	end

	local rounded = math.Round(offset)

	if (rounded != lastSent and RealTime() >= nextSend) then
		lastSent = rounded
		nextSend = RealTime() + SEND_DELAY

		net.Start("ixFreelook")
			net.WriteInt(rounded, 8)
		net.SendToServer()
	end
end

-- only the view, so the body, the weapon and the aim stay where they are
-- changed in place without returning anything, so other hooks still get to run
function PLUGIN:CalcView(client, origin, angles)
	if (offset == 0 or IsBlocked(client) or IsThirdPerson(client)) then return end

	angles.y = angles.y + offset
end

function PLUGIN:PrePlayerDraw(client)
	-- the staring crowd of the sanity plugin turns the head too
	if (client.ixStaring) then return end

	local current = client.ixFreelookHead
	local wanted

	if (client == LocalPlayer()) then
		wanted = offset
	else
		wanted = client:GetNW2Int("ixFreelook", 0)

		if (current) then
			wanted = Lerp(1 - math.exp(-HEAD_SPEED * FrameTime()), current, wanted)
		end
	end

	if (math.abs(wanted) < 0.1) then
		if (!current) then return end

		wanted = 0
		client.ixFreelookHead = nil
	else
		client.ixFreelookHead = wanted
	end

	client:SetPoseParameter("head_yaw", math.Clamp(wanted, -HEAD_LIMIT, HEAD_LIMIT))
	client:InvalidateBoneCache()
end
