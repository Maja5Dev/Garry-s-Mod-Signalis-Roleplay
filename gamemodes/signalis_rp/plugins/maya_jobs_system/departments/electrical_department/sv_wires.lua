local PLUGIN = PLUGIN

util.AddNetworkString("ixElectricalWire")
util.AddNetworkString("ixElectricalWireRemove")
util.AddNetworkString("ixElectricalWireClear")
util.AddNetworkString("ixElectricalWireCarry")

local PIN_DISTANCE = 160
local MATCH_DISTANCE = 8 * 8 -- how far a saved wire's end can be from its machine
local WIRE_SOUND = "eternalis/environment/mechanics/metal/take.wav"
local CONNECT_SOUND = "buttons/lever7.wav"

PLUGIN.wires = PLUGIN.wires or {}
PLUGIN.nextWireID = PLUGIN.nextWireID or 1

function PLUGIN:HasWires(entity)
	for _, wire in pairs(self.wires) do
		if (wire.a == entity or wire.b == entity) then
			return true
		end
	end

	return false
end

-- Clients draw and list wires that end at entities they don't know about yet, so positions and names are sent too.
function PLUGIN:SyncWire(id, client)
	local wire = self.wires[id]

	net.Start("ixElectricalWire")
		net.WriteUInt(id, 16)
		net.WriteBool(wire.broken)

		for _, entity in ipairs({wire.a, wire.b}) do
			net.WriteUInt(entity:EntIndex(), 16)
			net.WriteVector(entity:WorldSpaceCenter())
			net.WriteString(self:GetNodeName(entity))
		end

		net.WriteUInt(#wire.points, 5)

		for _, point in ipairs(wire.points) do
			net.WriteVector(point)
		end

	if (client) then
		net.Send(client)
	else
		net.Broadcast()
	end
end

function PLUGIN:SyncWiresOf(entity)
	for id, wire in pairs(self.wires) do
		if (wire.a == entity or wire.b == entity) then
			self:SyncWire(id)
		end
	end
end

function PLUGIN:PlayerLoadedCharacter(client)
	net.Start("ixElectricalWireClear")
	net.Send(client)

	for id in pairs(self.wires) do
		self:SyncWire(id, client)
	end
end

function PLUGIN:AddWire(a, b, points, bBroken)
	local id = self.nextWireID

	self.nextWireID = id % 65535 + 1
	self.wires[id] = {a = a, b = b, points = points, broken = bBroken or false}
	self:SyncWire(id)

	return id
end

function PLUGIN:RemoveWire(id)
	local wire = self.wires[id]

	if (!wire) then return end

	self.wires[id] = nil

	net.Start("ixElectricalWireRemove")
		net.WriteUInt(id, 16)
	net.Broadcast()

	-- A machine with no wires left goes back to working on its own
	for _, entity in ipairs({wire.a, wire.b}) do
		if (IsValid(entity) and self:WorksUnwired(entity) and !self:HasWires(entity)) then
			self:SetPowered(entity, nil)
		end
	end
end

function PLUGIN:RemoveWiresOf(entity)
	for id, wire in pairs(self.wires) do
		if (wire.a == entity or wire.b == entity) then
			self:RemoveWire(id)
		end
	end
end

function PLUGIN:ClearWires()
	self.wires = {}

	net.Start("ixElectricalWireClear")
	net.Broadcast()
end

function PLUGIN:SetWireBroken(id, bBroken)
	self.wires[id].broken = bBroken
	self:SyncWire(id)
end

function PLUGIN:BreakWire(id)
	local wire = self.wires[id]

	self:SetWireBroken(id, true)
	self:Spark(wire.points[math.ceil(#wire.points / 2)] or LerpVector(0.5, wire.a:WorldSpaceCenter(),
		wire.b:WorldSpaceCenter()))
	self:Alert("powerAlertWire", self:GetNodeName(wire.a), self:GetNodeName(wire.b))
end

function PLUGIN:AreConnected(a, b)
	for _, wire in pairs(self.wires) do
		if ((wire.a == a and wire.b == b) or (wire.a == b and wire.b == a)) then
			return true
		end
	end

	return false
end

function PLUGIN:FindCable(client, metres)
	for _, item in pairs(client:GetCharacter():GetInventory():GetItemsByUniqueID("cable_reel")) do
		if (item:GetData("cable", item.cableLength) >= metres) then
			return item
		end
	end
end

-- Staff don't need cable, so they can wire up a map.
function PLUGIN:TakeCable(client, metres)
	if (client:IsStaff()) then
		return true
	end

	local item = self:FindCable(client, metres)

	if (!item) then
		client:NotifyLocalized("powerNeedCable", math.ceil(metres))
		return false
	end

	local left = math.floor(item:GetData("cable", item.cableLength) - metres)

	if (left <= 0) then
		item:Remove()
	else
		item:SetData("cable", left)
	end

	return true
end

-- Wires being laid. The last point of one is always wherever the player is.
local function SendCarry(client, wire)
	net.Start("ixElectricalWireCarry")
		net.WriteBool(wire != nil)

		if (wire) then
			net.WriteVector(wire.start:WorldSpaceCenter())
			net.WriteUInt(#wire.points, 5)

			for _, point in ipairs(wire.points) do
				net.WriteVector(point)
			end
		end
	net.Send(client)
end

local function GetLength(wire, position)
	local last = wire.start:WorldSpaceCenter()
	local length = 0

	for _, point in ipairs(wire.points) do
		length = length + last:Distance(point)
		last = point
	end

	return PLUGIN:UnitsToMetres(length + last:Distance(position))
end

function PLUGIN:IsCarryingWire(client)
	local wire = client.ixElectricalWire

	if (wire and !IsValid(wire.start)) then
		self:CancelWire(client)
		return false
	end

	return wire != nil
end

function PLUGIN:StartWire(client, entity)
	client.ixElectricalWire = {start = entity, points = {}}

	client:EmitSound(WIRE_SOUND, 60)
	client:NotifyLocalized("powerWireStarted")
	SendCarry(client, client.ixElectricalWire)
end

function PLUGIN:CancelWire(client)
	if (!client.ixElectricalWire) then return end

	client.ixElectricalWire = nil
	SendCarry(client, nil)
end

-- Walls of the map, and props that are frozen in place
local function CanPinTo(trace)
	if (trace.HitSky) then
		return false
	elseif (trace.HitWorld) then
		return true
	end

	local entity = trace.Entity

	if (!IsValid(entity) or entity:IsDoor()) then
		return false
	elseif (entity:GetClass() == "func_brush") then
		return true
	end

	local physics = entity:GetPhysicsObject()

	return entity:GetClass() == "prop_physics" and IsValid(physics) and !physics:IsMotionEnabled()
end

function PLUGIN:PinWire(client)
	local wire = client.ixElectricalWire
	local trace = util.TraceLine({
		start = client:GetShootPos(),
		endpos = client:GetShootPos() + client:GetAimVector() * PIN_DISTANCE,
		filter = client
	})

	if (!CanPinTo(trace)) then
		client:NotifyLocalized("powerWireNoWall")
		return
	end

	local position = trace.HitPos + trace.HitNormal

	if (#wire.points >= self.maxWirePoints) then
		client:NotifyLocalized("powerWireTooManyPoints")
		return
	end

	local maximum = ix.config.Get("electricalWireMaxLength")

	if (GetLength(wire, position) > maximum) then
		client:NotifyLocalized("powerWireTooLong", maximum)
		return
	end

	wire.points[#wire.points + 1] = position
	client:EmitSound(WIRE_SOUND, 60)
	SendCarry(client, wire)
end

function PLUGIN:FinishWire(client, entity)
	local wire = client.ixElectricalWire

	if (entity == wire.start) then
		self:CancelWire(client)
		client:NotifyLocalized("powerWireCancelled")
		return
	end

	if (self:AreConnected(wire.start, entity)) then
		client:NotifyLocalized("powerWireExists")
		return
	end

	local length = GetLength(wire, entity:WorldSpaceCenter())
	local maximum = ix.config.Get("electricalWireMaxLength")

	if (length > maximum) then
		client:NotifyLocalized("powerWireTooLong", maximum)
		return
	end

	if (!self:TakeCable(client, length)) then return end

	self:AddWire(wire.start, entity, wire.points)
	self:CancelWire(client)

	entity:EmitSound(CONNECT_SOUND, 65)
	client:NotifyLocalized("powerWireConnected")
	ix.log.Add(client, "electricalAction", "connect wire from " .. self:GetNodeName(wire.start), self:GetNodeName(entity))
end

function PLUGIN:KeyPress(client, key)
	if (key == IN_USE and client:KeyDown(IN_WALK) and self:IsCarryingWire(client)) then
		self:PinWire(client)
	end
end

function PLUGIN:PlayerDeath(client)
	self:CancelWire(client)
end

function PLUGIN:PrePlayerLoadedCharacter(client)
	self:CancelWire(client)
end

-- Machines have no ID that survives a restart, so the ends of a wire are saved as a class and a position.
local function GetEndData(entity)
	return {class = entity:GetClass(), pos = entity:GetPos()}
end

local function FindEnd(info)
	local closest, closestDistance = nil, MATCH_DISTANCE

	for _, entity in ipairs(ents.FindByClass(info.class)) do
		local distance = entity:GetPos():DistToSqr(info.pos)

		if (distance <= closestDistance) then
			closest, closestDistance = entity, distance
		end
	end

	return closest
end

function PLUGIN:GetWireData()
	local data = {}

	for _, wire in pairs(self.wires) do
		if (IsValid(wire.a) and IsValid(wire.b)) then
			data[#data + 1] = {
				a = GetEndData(wire.a),
				b = GetEndData(wire.b),
				points = wire.points,
				broken = wire.broken
			}
		end
	end

	return data
end

function PLUGIN:LoadWireData(data)
	for _, info in ipairs(data) do
		local a, b = FindEnd(info.a), FindEnd(info.b)

		if (a and b) then
			self:AddWire(a, b, info.points, info.broken)
		end
	end
end
