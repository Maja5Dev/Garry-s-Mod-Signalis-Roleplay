local PLUGIN = PLUGIN

local REACH = 96
local BUTTON_DISTANCE = 96 -- how far from a door its buttons can be, others are remote controls
local TOUCH_DISTANCE = 8 -- buttons this close belong to the door, even if the map doesn't say so
local FLOOR_DISTANCE = 100 -- how high the buttons in a cabin can be above or below the one next to its doors

local ACCEPT_SOUND = "eternalis/signalis_ui/confirm.wav"
local DENY_SOUND = "eternalis/ui/denied_01.wav"

local BUTTON_CLASSES = {
	func_button = true,
	func_rot_button = true
}

local OPEN_INPUTS = {
	open = true,
	toggle = true
}

util.AddNetworkString("ixKeycardUse")

ix.log.AddType("keycardChange", function(client, item, access, bGranted)
	return string.format("%s %s %s access %s card #%d (%s).", client:Name(), bGranted and "gave" or "took", access,
		bGranted and "to" or "from", item:GetID(), item:GetData("name", "nobody"))
end)

ix.log.AddType("doorAccess", function(client, entity, access)
	return string.format("%s set the access of %s #%d to %s.", client:Name(), entity:GetClass(), entity:MapCreationID(), access)
end)

-- Lua can't ask a button what it does, so it has to be remembered while the map loads
function PLUGIN:EntityKeyValue(entity, key, value)
	if (!BUTTON_CLASSES[entity:GetClass()] or !key:lower():StartsWith("on")) then return end

	-- newer maps separate these with an escape character
	local target, input = value:match("^([^,\27]+)[,\27]([^,\27]+)")
	if (!target) then return end

	entity.ixOutputs = entity.ixOutputs or {}
	entity.ixOutputs[#entity.ixOutputs + 1] = {target = target:lower(), input = input:lower()}
end

local function IsTarget(target, name)
	if (target:EndsWith("*")) then
		return name:StartsWith(target:sub(1, -2))
	end

	return target == name
end

-- Where a door is while it's closed, and its size
local function GetClosed(door)
	local position = door:GetPos()

	if (door:GetClass() == "func_door" and !IsValid(door:GetParent())) then
		position = door:GetInternalVariable("m_vecPosition1")
	end

	local mins, maxs = door:WorldSpaceAABB()
	local offset = position - door:GetPos()

	return position, mins + offset, maxs + offset
end

local function GetBoxDistance(point, mins, maxs)
	local closest = Vector(
		math.Clamp(point.x, mins.x, maxs.x),
		math.Clamp(point.y, mins.y, maxs.y),
		math.Clamp(point.z, mins.z, maxs.z)
	)

	return closest:Distance(point)
end

local function Opens(button, door, distance)
	if (distance <= TOUCH_DISTANCE) then return true end

	local name = door:GetName():lower()
	if (name == "") then return false end

	for _, output in ipairs(button.ixOutputs or {}) do
		if (OPEN_INPUTS[output.input] and IsTarget(output.target, name)) then
			return true
		end
	end

	return false
end

-- The buttons next to a door, each with the half of the door that it's closest to
function PLUGIN:GetDoorButtons(doors)
	local buttons = {}

	for class in pairs(BUTTON_CLASSES) do
		for _, button in ipairs(ents.FindByClass(class)) do
			local position = button:WorldSpaceCenter()
			local bOpens, closest, closestDistance = false, nil, BUTTON_DISTANCE

			for _, door in ipairs(doors) do
				local _, mins, maxs = GetClosed(door)
				local distance = GetBoxDistance(position, mins, maxs)

				if (distance < closestDistance) then
					closest, closestDistance = door, distance
				end

				bOpens = bOpens or Opens(button, door, distance)
			end

			if (closest and bOpens) then
				buttons[#buttons + 1] = {entity = button, door = closest}
			end
		end
	end

	return buttons
end

-- The button stays locked, it's only pressed by this plugin when someone has the right card. That way nothing else can
-- use it, and the map can still lock it while an elevator is moving.
local function LockButton(button, reader)
	if (!button.ixReader) then
		button.ixMapLocked = tobool(button:GetInternalVariable("m_bLocked"))
	end

	button.ixReader = reader
	button:SetSaveValue("m_bLocked", true)
end

local function AddReader(button, access, parent, position, normal, info)
	LockButton(button, {entity = button, access = access})

	-- everything clients need for the screen
	info.button = button:EntIndex()
	info.parent = parent:EntIndex()
	info.position = position
	info.normal = normal
	info.access = access

	PLUGIN.readers[#PLUGIN.readers + 1] = info
end

-- side is where the reader is, everyone can leave from the other one. Without a side both of them need a card.
function PLUGIN:AddDoor(doors, access, side)
	local buttons = self:GetDoorButtons(doors)

	for _, door in ipairs(doors) do
		-- without buttons the door itself is used
		door.ixReader = #buttons == 0 and {entity = door, access = access, side = side} or nil
	end

	for _, info in ipairs(buttons) do
		local origin, mins, maxs = GetClosed(info.door)
		local offset = info.entity:WorldSpaceCenter() - (mins + maxs) / 2
		local size = maxs - mins
		local normal = size.x < size.y and Vector(offset.x < 0 and -1 or 1, 0, 0) or Vector(0, offset.y < 0 and -1 or 1, 0)

		if (side and normal:Dot(side) < 0) then continue end

		-- onto the surface of the door
		local position = info.entity:WorldSpaceCenter()
		local distance = math.abs(size:Dot(normal)) / 2 - offset:Dot(normal)

		-- buttons that aren't on the door have their screen on themselves
		if (GetBoxDistance(position, mins, maxs) > TOUCH_DISTANCE) then
			distance = math.abs((info.entity:OBBMaxs() - info.entity:OBBMins()):Dot(normal)) / 2
		end

		position = position + normal * (distance + 0.2)

		AddReader(info.entity, access, info.door, WorldToLocal(position, angle_zero, origin, info.door:GetAngles()), normal, {
			door = (mins + maxs) / 2,
			bDouble = #doors > 1
		})
	end
end

local function GetCabin(button)
	local parent = button:GetParent()

	if (IsValid(parent) and parent:GetClass() == "func_tracktrain") then
		return parent
	end
end

function PLUGIN:AddElevatorButton(button, access)
	local cabin = GetCabin(button)
	local parent = cabin or button
	local position = button:WorldSpaceCenter()
	local normal = vector_origin

	if (cabin) then
		-- buttons are on the wall, so the light has to be on the side of the middle
		local offset = cabin:WorldSpaceCenter() - position

		if (math.abs(offset.x) > math.abs(offset.y)) then
			normal = Vector(offset.x < 0 and -1 or 1, 0, 0)
		else
			normal = Vector(0, offset.y < 0 and -1 or 1, 0)
		end
	end

	local size = button:OBBMaxs() - button:OBBMins()
	position = parent:WorldToLocal(position + normal * (math.abs(size:Dot(normal)) / 2 + 0.5))

	AddReader(button, access, parent, position, normal, {bElevator = true})
end

-- Pressing the floor the cabin is already on opens its doors, so nobody has to stay in there without a card
local function IsOnFloor(button)
	if (!GetCabin(button) or button:GetName() == "") then return false end

	local height = button:WorldSpaceCenter().z

	for _, other in ipairs(ents.FindByName(button:GetName())) do
		if (other != button and !GetCabin(other) and math.abs(other:WorldSpaceCenter().z - height) < FLOOR_DISTANCE) then
			return true
		end
	end

	return false
end

local function GetMapRules()
	for prefix, rules in pairs(PLUGIN.maps) do
		if (game.GetMap():lower():StartsWith(prefix)) then
			return rules
		end
	end
end

local function GetDoorPair(door)
	return ix.plugin.Get("maya_door_welding"):GetDoors(door)
end

-- What someone set with /DoorAccess, for a door this can be saved on either half
function PLUGIN:GetSaved(entities)
	for _, entity in ipairs(entities) do
		local saved = self.saved[entity:MapCreationID()]

		if (saved) then
			return saved
		end
	end
end

function PLUGIN:SetupReaders()
	for _, entity in ents.Iterator() do
		if (entity.ixReader and BUTTON_CLASSES[entity:GetClass()]) then
			entity:SetSaveValue("m_bLocked", entity.ixMapLocked)
		end

		entity.ixReader = nil
	end

	self.readers = {}

	if (ix.config.Get("keycardsEnabled", true)) then
		local rules = GetMapRules() or {}

		for name, rule in pairs(rules.doors or {}) do
			local door = ents.FindByName(name)[1]
			local doors = IsValid(door) and GetDoorPair(door)

			if (doors and !self:GetSaved(doors)) then
				self:AddDoor(doors, rule[1], rule[2])
			end
		end

		for name, floors in pairs(rules.elevators or {}) do
			for floor, access in pairs(floors) do
				for _, button in ipairs(ents.FindByName(name .. floor)) do
					if (GetCabin(button) and !self:GetSaved({button})) then
						self:AddElevatorButton(button, access)
					end
				end
			end
		end

		for id, saved in pairs(self.saved) do
			local entity = ents.GetMapCreatedEntity(id)

			if (IsValid(entity) and #saved.access > 0) then
				if (BUTTON_CLASSES[entity:GetClass()]) then
					self:AddElevatorButton(entity, saved.access)
				else
					self:AddDoor(GetDoorPair(entity), saved.access, saved.side)
				end
			end
		end
	end

	SetNetVar("keycardReaders", self.readers)
end

-- The halves of the door that someone looks at, or the button if it isn't next to a door
function PLUGIN:FindTarget(client)
	local trace = util.TraceLine({
		start = client:GetShootPos(),
		endpos = client:GetShootPos() + client:GetAimVector() * REACH,
		filter = client
	})
	local entity = trace.Entity
	if (!IsValid(entity) or entity:MapCreationID() == -1) then return end

	if (BUTTON_CLASSES[entity:GetClass()]) then
		-- these are parented to the doors of the elevator, but the floors are what's locked
		if (IsValid(entity:GetParent())) then
			return {entity}, true
		end

		for _, door in ipairs(ents.FindInSphere(trace.HitPos, BUTTON_DISTANCE)) do
			if (door:IsDoor()) then
				for _, info in ipairs(self:GetDoorButtons(GetDoorPair(door))) do
					if (info.entity == entity) then
						return GetDoorPair(door)
					end
				end
			end
		end

		return {entity}, true
	end

	local door = ix.plugin.Get("maya_door_welding"):FindDoor(entity)

	if (door and door:MapCreationID() != -1) then
		return GetDoorPair(door)
	end
end

-- access is a list, an empty one lets everyone in and nil goes back to the rules of the map
function PLUGIN:SetAccess(client, access)
	local entities, bButton = self:FindTarget(client)
	if (!entities) then return false end

	for _, entity in ipairs(entities) do
		self.saved[entity:MapCreationID()] = nil
	end

	if (access) then
		local side

		if (!bButton) then
			local _, mins, maxs = GetClosed(entities[1])
			local offset, size = client:GetPos() - (mins + maxs) / 2, maxs - mins

			side = size.x < size.y and Vector(offset.x < 0 and -1 or 1, 0, 0) or Vector(0, offset.y < 0 and -1 or 1, 0)
		end

		self.saved[entities[1]:MapCreationID()] = {access = access, side = side}
	end

	self:SetupReaders()
	self:SaveAccess()

	ix.log.Add(client, "doorAccess", entities[1], access and (#access > 0 and table.concat(access, ", ") or "none") or "default")

	return true
end

function PLUGIN:SaveAccess()
	local data = {}

	for id, saved in pairs(self.saved) do
		data[#data + 1] = {id = id, access = saved.access, side = saved.side}
	end

	self:SetData(data)
end

function PLUGIN:LoadData()
	self.saved = {}

	for _, info in ipairs(self:GetData() or {}) do
		self.saved[info.id] = {access = info.access, side = info.side}
	end
end

-- The map is complete by then, and so are the doors of other plugins
function PLUGIN:PostLoadData()
	self.bLoaded = true
	self:SetupReaders()
end

-- What the map does to the lock is remembered, and nothing except a card can press the button
function PLUGIN:AcceptInput(entity, input)
	if (!entity.ixReader or !BUTTON_CLASSES[entity:GetClass()]) then return end

	input = input:lower()

	if (input == "lock" or input == "unlock") then
		entity.ixMapLocked = input == "lock"
		return true
	elseif (input == "press" or input == "pressin" or input == "pressout") then
		if (!self.bPressing) then
			return true
		end
	end
end

function PLUGIN:PressButton(client, button)
	button:SetSaveValue("m_bLocked", false)
	self.bPressing = true

	button:Input("Press", client, client)

	self.bPressing = false
	button:SetSaveValue("m_bLocked", true)
end

-- Writes the department of the owner on their card
function PLUGIN:UpdateJobAccess(character)
	local job = ix.plugin.Get("maya_jobs_system"):GetJob(character)
	local access = job and self.departments[job.department]

	for _, item in pairs(character:GetInventory():GetItemsByBase("base_id_cards")) do
		local charID = item:GetData("charId")
		local bOwn = charID == character:GetID() or (charID == nil and item:GetData("name") == character:GetName())

		if (bOwn and item:GetData("jobAccess") != access) then
			item:SetData("jobAccess", access)
		end
	end
end

function PLUGIN:CharacterJobChanged(character)
	self:UpdateJobAccess(character)
end

function PLUGIN:PlayerLoadedCharacter(client, character)
	self:UpdateJobAccess(character)
end

-- Returns whether the card fits. The screen and the sound are for everyone close to it
function PLUGIN:UseCard(client, reader)
	-- someone could have gotten a new card since they have their job
	self:UpdateJobAccess(client:GetCharacter())

	local bFits = self:FindCard(client, reader.access) != nil

	if (!bFits) then
		client:NotifyLocalized("keycardDenied", self:GetAccessText(reader.access, client))
	end

	reader.entity:EmitSound(bFits and ACCEPT_SOUND or DENY_SOUND, 60, 100, 0.6)

	net.Start("ixKeycardUse")
		net.WriteUInt(reader.entity:EntIndex(), 16)
		net.WriteBool(bFits)
	net.SendPVS(reader.entity:WorldSpaceCenter())

	return bFits
end

function PLUGIN:PlayerUse(client, entity)
	local reader = entity.ixReader
	if (!reader) then return end

	local bButton = BUTTON_CLASSES[entity:GetClass()]

	-- the other side of a door without buttons
	if (reader.side and (client:GetPos() - entity:WorldSpaceCenter()):Dot(reader.side) < 0) then return end

	-- This runs again for as long as the key is held, and more than once for a single press. A door that was just unlocked
	-- has to get the same answer every time.
	local last = client.ixLastCardUse
	local bRepeated = last and last.entity == entity and last.time + 0.3 > CurTime()

	if (bRepeated) then
		last.time = CurTime()
	else
		last = {entity = entity, time = CurTime()}
		client.ixLastCardUse = last

		if (!client:Alive() or client:IsRestricted() or !client:GetCharacter()) then
			last.bFits = false
		elseif (bButton and entity.ixMapLocked) then
			-- the elevator is moving
			last.bFits = false
		else
			last.bFits = bButton and IsOnFloor(entity) or self:UseCard(client, reader)

			if (bButton and last.bFits) then
				self:PressButton(client, entity)
			end
		end
	end

	if (bButton or !last.bFits) then
		return false
	end
end
