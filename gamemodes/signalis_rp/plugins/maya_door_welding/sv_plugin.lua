local PLUGIN = PLUGIN

local REACH = 96
local PAIR_TOLERANCE = 8 -- how far apart the two halves of a double door can be
local TOOL_WEAR = 4 -- condition that one finished weld or cut costs
local RATTLE_SOUND = "doors/door_locked2.wav"

local DOOR_CLASSES = {
	func_door = true,
	func_door_rotating = true,
	prop_door_rotating = true
}

ix.log.AddType("doorWeld", function(client, door)
	return string.format("%s welded door #%d shut.", client:Name(), door:MapCreationID())
end, FLAG_WARNING)

ix.log.AddType("doorWeldCut", function(client, door)
	return string.format("%s cut welded door #%d open.", client:Name(), door:MapCreationID())
end, FLAG_WARNING)

ix.log.AddType("doorLockPlace", function(client, door, lockID)
	return string.format("%s put lock %s on door #%d.", client:Name(), lockID, door:MapCreationID())
end)

ix.log.AddType("doorLockTake", function(client, lockID)
	return string.format("%s took off door lock %s.", client:Name(), lockID)
end)

ix.log.AddType("doorLockCut", function(client, lockID)
	return string.format("%s destroyed door lock %s.", client:Name(), lockID)
end, FLAG_WARNING)

ix.log.AddType("doorUnseal", function(client, door)
	return string.format("%s removed the weld and lock of door #%d as an admin.", client:Name(), door:MapCreationID())
end, FLAG_WARNING)

-- someone can hold a button for a while, they don't need to be told ten times a second
local function Notify(client, phrase)
	if ((client.ixNextWeldNotify or 0) > CurTime()) then return end

	client.ixNextWeldNotify = CurTime() + 2
	client:NotifyLocalized(phrase)
end

function PLUGIN:GetTrace(client)
	return util.TraceLine({
		start = client:GetShootPos(),
		endpos = client:GetShootPos() + client:GetAimVector() * REACH,
		filter = client
	})
end

-- Maps put buttons and details on their doors, those count as the door
function PLUGIN:FindDoor(entity)
	while (IsValid(entity)) do
		if (DOOR_CLASSES[entity:GetClass()]) then
			return entity
		end

		entity = entity:GetParent()
	end
end

-- How big the leaf is from its center in a direction
local function GetExtent(leaf, direction)
	local extent = 0

	for i, axis in ipairs(leaf.axes) do
		extent = extent + math.abs(axis:Dot(direction)) * leaf.half[i]
	end

	return extent
end

-- Some gates are a big prop that is attached to a small hidden door
local function GetBody(door)
	local body, size = door, (door:OBBMaxs() - door:OBBMins()):LengthSqr()

	for _, child in ipairs(door:GetChildren()) do
		local childSize = (child:OBBMaxs() - child:OBBMins()):LengthSqr()

		if (child:GetClass() == "prop_dynamic" and childSize > size) then
			body, size = child, childSize
		end
	end

	return body
end

-- Where a door is while it's closed. Away points from the edge that opens to the other side of the door: where a sliding
-- door goes, or where the hinges of a rotating one are.
local function GetLeaf(door)
	local position, angles = door:GetPos(), door:GetAngles()
	local bParented = IsValid(door:GetParent())
	local class = door:GetClass()
	local body = door
	local away

	if (class == "func_door") then
		local closed = door:GetInternalVariable("m_vecPosition1")
		local open = door:GetInternalVariable("m_vecPosition2")

		away = open - closed

		body = GetBody(door)
		position, angles = body:GetPos(), body:GetAngles()

		-- these are relative to the parent
		if (!bParented) then
			position = position - door:GetPos() + closed
		end
	elseif (!bParented) then
		local closed = door:GetInternalVariable(class == "prop_door_rotating" and "m_angRotationClosed" or "m_vecAngle1")

		if (isvector(closed)) then
			closed = Angle(closed.x, closed.y, closed.z)
		end

		angles = closed or angles
	end

	local center = LocalToWorld(body:OBBCenter(), angle_zero, position, angles)

	if (!away) then
		away = position - center
		away.z = 0
	end

	-- something that doesn't open to any side
	if (away:Length() < 1) then return end

	away:Normalize()

	local half = (body:OBBMaxs() - body:OBBMins()) / 2

	return {
		center = center,
		away = away,
		axes = {angles:Forward(), angles:Right(), angles:Up()},
		half = {half.x, half.y, half.z}
	}
end

-- Two leaves that touch each other and open to opposite sides
local function IsPair(leaf, other)
	if (leaf.away:Dot(other.away) > -0.95) then return false end

	local offset = other.center - leaf.center
	local distance = -offset:Dot(leaf.away)

	if (distance <= 0) then return false end
	if ((offset + leaf.away * distance):Length() > PAIR_TOLERANCE) then return false end

	return math.abs(distance - GetExtent(leaf, leaf.away) - GetExtent(other, leaf.away)) <= PAIR_TOLERANCE
end

-- The door and its other half if it has one. Helix only knows about the double doors of prop_door_rotating
function PLUGIN:GetDoors(door)
	-- looking through every door of the map once is enough
	if (door.ixWeldPartner == false) then
		return {door}
	end

	local partner = IsValid(door.ixWeldPartner) and door.ixWeldPartner or door:GetDoorPartner()

	if (!IsValid(partner)) then
		partner = nil

		local leaf = GetLeaf(door)

		for _, other in ipairs(leaf and ents.FindByClass(door:GetClass()) or {}) do
			local otherLeaf = other != door and GetLeaf(other)

			if (otherLeaf and IsPair(leaf, otherLeaf)) then
				partner = other
				break
			end
		end
	end

	if (partner) then
		door.ixWeldPartner = partner
		partner.ixWeldPartner = door
	else
		door.ixWeldPartner = false
	end

	return {door, partner}
end

function PLUGIN:IsClosed(doors)
	for _, door in ipairs(doors) do
		local bClosed

		if (door:GetClass() == "prop_door_rotating") then
			bClosed = door:GetInternalVariable("m_eDoorState") == 0
		else
			bClosed = door:GetInternalVariable("m_toggle_state") == 1
		end

		if (!bClosed) then return false end
	end

	return true
end

-- How far the surface of the doors is from a point in the middle of them
local function GetSurface(doors, point, normal, extent)
	local trace = util.TraceLine({
		start = point + normal * (extent + 8),
		endpos = point,
		filter = function(entity)
			return table.HasValue(doors, entity)
				or entity:GetClass() == "prop_dynamic" and table.HasValue(doors, entity:GetParent())
		end,
		ignoreworld = true
	})

	if (trace.Hit and !trace.StartSolid) then
		return (trace.HitPos - point):Dot(normal)
	end

	return extent
end

-- The line where a door opens: between the halves of a double door, otherwise along the edge that touches the frame
function PLUGIN:GetSeam(doors)
	local leaf = GetLeaf(doors[1])
	if (!leaf) then return end

	local away = leaf.away
	local other = doors[2] and GetLeaf(doors[2])
	local normal

	if (math.abs(away.z) < 0.7) then
		normal = away:Cross(vector_up):GetNormalized()
	else
		local thinnest = math.huge

		for i, axis in ipairs(leaf.axes) do
			if (math.abs(axis.z) < 0.5 and leaf.half[i] < thinnest) then
				normal, thinnest = axis, leaf.half[i]
			end
		end
	end

	-- a single door that goes up or down is always welded to the floor
	if (!other and away.z < -0.7) then
		away = -away
	end

	local along = normal:Cross(away)
	local position = leaf.center - away * GetExtent(leaf, away)

	if (other) then
		position = (position + other.center - other.away * GetExtent(other, other.away)) / 2
	else
		-- onto the door, the frame would cover it
		position = position + away * 2
	end

	return {
		position = position,
		away = away,
		normal = normal,
		along = along,
		length = GetExtent(leaf, along) * 2,
		extent = GetExtent(leaf, normal),
		bDouble = other != nil
	}
end

-- Doors on maps are opened by buttons, so they have to be locked and can't get any inputs. Whatever the map or a key does
-- to the lock of the door in the meantime is remembered for later.
function PLUGIN:UpdateDoor(door)
	local bSealed = (IsValid(door.ixWeld) and door.ixWeld.bDone or IsValid(door.ixLock) and door.ixLock:GetLocked()) or nil
	if (bSealed == door.ixSealed) then return end

	if (bSealed) then
		door.ixWasLocked = door:IsLocked() or false
	end

	door.ixSealed = bSealed
	door:SetSaveValue("m_bLocked", bSealed or door.ixWasLocked)
end

local function Rattle(door)
	if ((door.ixNextRattle or 0) > CurTime()) then return end

	-- a button opens both halves
	for _, v in ipairs(PLUGIN:GetDoors(door)) do
		v.ixNextRattle = CurTime() + 1
	end

	door:EmitSound(RATTLE_SOUND, 70)
end

local OPEN_INPUTS = {
	open = true,
	openawayfrom = true,
	toggle = true,
	use = true
}

function PLUGIN:AcceptInput(entity, input)
	if (!entity.ixSealed) then return end

	input = input:lower()

	if (input == "lock" or input == "unlock") then
		entity.ixWasLocked = input == "lock"
		return true
	elseif (OPEN_INPUTS[input]) then
		Rattle(entity)
		return true
	end
end

function PLUGIN:PlayerUse(client, entity)
	if (!entity.ixSealed) then return end

	local bWelded = IsValid(entity.ixWeld) and entity.ixWeld.bDone
	local lock = entity.ixLock

	-- the schema lets admins toggle locks
	if (IsValid(lock) and client:Team() == FACTION_ADMIN and client:KeyDown(IN_SPEED)) then return end

	-- this runs twice every time
	if ((client.ixNextSealedUse or 0) > CurTime()) then return false end

	client.ixNextSealedUse = CurTime() + 0.5

	-- also the way out for whoever has the key but is on the other side of the door
	if (!bWelded and !client:IsRestricted() and client:GetCharacter() and self:FindKey(client, lock:GetLockID())) then
		lock:Toggle(client)
		return false
	end

	Rattle(entity)
	Notify(client, bWelded and "weldShut" or "doorLockBlocked")

	return false
end

local function Attach(entity, doors, name)
	entity.ixDoors = doors
	entity:SetParent(doors[1])

	for _, door in ipairs(doors) do
		door[name] = entity
	end
end

function PLUGIN:CreateWeld(doors)
	local seam = self:GetSeam(doors)
	if (!seam) then return end

	-- exactly between the halves there can be a gap
	local point = seam.position + seam.away * 2

	local weld = ents.Create("ix_door_weld")
	weld:SetPos(seam.position)
	weld:SetAngles(seam.normal:AngleEx(seam.along))
	weld:SetLength(math.max(seam.length - 4, 1))
	weld:SetFront(GetSurface(doors, point, seam.normal, seam.extent))
	weld:SetBack(GetSurface(doors, point, -seam.normal, seam.extent))
	weld:Spawn()

	Attach(weld, doors, "ixWeld")

	return weld
end

-- Where a lock goes if someone at the eye position looks at the hit position
function PLUGIN:GetLockPosition(doors, eye, hit)
	local seam = self:GetSeam(doors)
	if (!seam) then return end

	local normal = (eye - seam.position):Dot(seam.normal) < 0 and -seam.normal or seam.normal
	local limit = math.max(seam.length / 2 - 10, 0)
	local offset = math.Clamp((hit - seam.position):Dot(seam.along), -limit, limit)
	local point = seam.position

	if (math.abs(seam.along.z) > 0.7) then
		-- not out of reach on tall doors
		offset = math.min(offset, 56 - seam.length / 2)
		point = point + seam.away * (seam.bDouble and 0 or 8)
	else
		point = point + seam.away * (seam.bDouble and 0 or math.Clamp((hit - point):Dot(seam.away), 6, 56))
	end

	point = point + seam.along * offset

	return point + normal * GetSurface(doors, point + seam.away * 2, normal, seam.extent), normal:Angle()
end

function PLUGIN:CreateLock(doors, position, angles, lockID, bLocked)
	local lock = ents.Create("ix_door_lock")
	lock:SetPos(position)
	lock:SetAngles(angles)
	lock:SetLockID(lockID)
	lock:SetLocked(bLocked)
	lock:Spawn()

	Attach(lock, doors, "ixLock")

	for _, door in ipairs(doors) do
		self:UpdateDoor(door)
	end

	return lock
end

-- Called by both entities when they are removed
function PLUGIN:Detach(entity, name)
	for _, door in ipairs(entity.ixDoors or {}) do
		if (IsValid(door) and door[name] == entity) then
			door[name] = nil
			self:UpdateDoor(door)
		end
	end

	self:SaveDoors()
end

-- Runs while someone uses the welder. Returns what they work on and where the sparks are, or nothing if there's nothing to do
function PLUGIN:UseWelder(client, weapon, bCut, time)
	local entity = self:GetTrace(client).Entity
	if (!IsValid(entity)) then return end

	local lock = entity:GetClass() == "ix_door_lock" and entity
	local door = !lock and self:FindDoor(entity)
	local target, total, position, normal

	-- a lock on the other side can be cut through the door
	if (door and bCut and !IsValid(door.ixWeld) and IsValid(door.ixLock)) then
		lock = door.ixLock
	end

	if (lock) then
		total = ix.config.Get("doorLockCutTime", 25)
		target, position, normal = lock, lock:WorldSpaceCenter() + lock:GetForward() * 2, lock:GetForward()
		lock:Cut(client, time / total)
	elseif (door and bCut) then
		target = door.ixWeld
		if (!IsValid(target)) then return end

		total = ix.config.Get("doorWeldCutTime", 20)
		position, normal = target:GetTip(client:GetShootPos())
		target:AddProgress(client, -time / total)
	elseif (door) then
		local doors = self:GetDoors(door)
		target = door.ixWeld

		if (IsValid(target) and target:GetProgress() >= 1) then
			-- not right after they finished it
			if (target:GetLastWork() + 2 < CurTime()) then
				Notify(client, "weldAlready")
			end

			return
		end

		if (!self:IsClosed(doors)) then
			Notify(client, "weldNotClosed")
			return
		end

		target = IsValid(target) and target or self:CreateWeld(doors)
		if (!target) then return end

		total = ix.config.Get("doorWeldTime", 15)
		position, normal = target:GetTip(client:GetShootPos())
		target:AddProgress(client, time / total)
	else
		return
	end

	-- last, a broken welder is taken out of their hands
	if (weapon.ixItem) then
		ix.condition.Wear(weapon.ixItem, TOOL_WEAR * time / total)
	end

	return target, position, normal
end

local function GiveItem(client, uniqueID, data)
	if (!client:GetCharacter():GetInventory():Add(uniqueID, 1, data)) then
		ix.item.Spawn(uniqueID, client, nil, nil, data)
	end
end

-- The doors someone could put a lock on, or nil and the reason
local function GetLockDoors(client)
	local trace = PLUGIN:GetTrace(client)

	-- it would be nil on a door that has one already
	if (IsValid(trace.Entity) and trace.Entity:GetClass() == "ix_door_lock") then
		return nil, "doorLockHasOne"
	end

	local door = PLUGIN:FindDoor(trace.Entity)

	if (!door) then
		return nil, "doorLockNoDoor"
	elseif (IsValid(door.ixLock)) then
		return nil, "doorLockHasOne"
	end

	local doors = PLUGIN:GetDoors(door)

	if (!PLUGIN:IsClosed(doors)) then
		return nil, "weldNotClosed"
	end

	return doors, trace
end

function PLUGIN:PlaceLock(client, item)
	local doors, trace = GetLockDoors(client)

	if (!doors) then
		client:NotifyLocalized(trace)
		return
	end

	local character, inventoryID = client:GetCharacter(), item.invID
	local time = ix.config.Get("doorLockPlaceTime", 4)

	client:SetAction("@doorLockPlacing", time)
	client:DoStaredAction(trace.Entity, function()
		client:SetAction()

		-- a lot can happen in the meantime
		if (!client:Alive() or client:IsRestricted() or client:GetCharacter() != character
			or !ix.item.instances[item.id] or item.invID != inventoryID) then
			return
		end

		doors, trace = GetLockDoors(client)

		if (!doors) then
			client:NotifyLocalized(trace)
			return
		end

		local position, angles = self:GetLockPosition(doors, client:GetShootPos(), trace.HitPos)

		if (!position) then
			client:NotifyLocalized("doorLockNoDoor")
			return
		end

		local lockID = item:GetData("lockID")

		-- it comes with its keys, they still fit when it's moved to another door
		if (!lockID) then
			lockID = math.random(100000, 999999)

			for _ = 1, 2 do
				GiveItem(client, "door_lock_key", {lockID = lockID})
			end
		end

		item:Remove()
		self:CreateLock(doors, position, angles, lockID, true):EmitSound("physics/metal/metal_box_impact_hard2.wav", 65)
		self:SaveDoors()

		ix.log.Add(client, "doorLockPlace", doors[1], lockID)
	end, time, function()
		if (IsValid(client)) then
			client:SetAction()
		end
	end)
end

function PLUGIN:TakeLock(client, lock)
	GiveItem(client, "door_lock", {lockID = lock:GetLockID()})
	ix.log.Add(client, "doorLockTake", lock:GetLockID())

	lock:EmitSound("physics/metal/metal_box_impact_soft2.wav", 65)
	lock:Remove()
end

function PLUGIN:SaveDoors()
	-- Before everything is loaded, or once the map is shutting down, this could overwrite it with nothing
	if (!self.bLoaded or ix.shuttingDown) then return end

	local data = {welds = {}, locks = {}}

	for _, weld in ipairs(ents.FindByClass("ix_door_weld")) do
		local door = weld.ixDoors and weld.ixDoors[1]

		if (weld.bDone and IsValid(door) and door.ixWeld == weld and door:MapCreationID() != -1) then
			data.welds[#data.welds + 1] = door:MapCreationID()
		end
	end

	for _, lock in ipairs(ents.FindByClass("ix_door_lock")) do
		local door = lock.ixDoors and lock.ixDoors[1]

		if (IsValid(door) and door.ixLock == lock and door:MapCreationID() != -1) then
			data.locks[#data.locks + 1] = {
				door = door:MapCreationID(),
				-- the door could be open
				pos = lock:GetLocalPos(),
				angles = lock:GetLocalAngles(),
				lockID = lock:GetLockID(),
				bLocked = lock:GetLocked()
			}
		end
	end

	self:SetData(data)
end

function PLUGIN:SaveData()
	self:SaveDoors()
end

function PLUGIN:LoadData()
	local data = self:GetData()

	for _, id in ipairs(data.welds or {}) do
		local door = self:FindDoor(ents.GetMapCreatedEntity(id))
		local weld = door and self:CreateWeld(self:GetDoors(door))

		if (weld) then
			weld:Finish()
		end
	end

	for _, info in ipairs(data.locks or {}) do
		local door = self:FindDoor(ents.GetMapCreatedEntity(info.door))

		if (door) then
			local position, angles = LocalToWorld(info.pos, info.angles, door:GetPos(), door:GetAngles())
			self:CreateLock(self:GetDoors(door), position, angles, info.lockID, info.bLocked)
		end
	end

	self.bLoaded = true
end
