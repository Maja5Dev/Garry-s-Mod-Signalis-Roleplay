local PLUGIN = PLUGIN

local CONFIRM_TIME = 30
local BATCH = 40 -- entities per step, all of them in one tick would freeze everyone
local STEP_TIME = 0.1
local BACKUP = "facility_backup"

-- Everything that keeps placed entities. Areas, doors, spawns and orders of the departments stay as they are.
local DATA_KEYS = {
	"containers",
	"electrical_department",
	"lootEntities",
	"maya_door_welding",
	"maya_intercom",
	"maya_labeled_props",
	"maya_noticeboard",
	"maya_safes",
	"maya_sanity",
	"maya_terminals",
	"maya_wages",
	"persistence",
	"persistent_corpses",
	"radioRepeaters",
	"rationDispensers",
	"saveitems",
	"vendingMachines",
	"vendor",
	"writing"
}

-- These plugins save more than entities
local KEPT_VALUES = {
	electrical_department = {"messages"},
	maya_terminals = {"messages", "lastID"}
}

ix.log.AddType("facilitySetup", function(client, action)
	return string.format("%s %s.", client:Name(), action)
end, FLAG_DANGER)

function PLUGIN:GetBackup()
	return ix.data.Get(BACKUP)
end

-- Both commands remove a lot, so they have to be used twice. The first time only tells what is there.
function PLUGIN:Confirm(client, action, callback)
	if (self.bBusy) then
		return "@facilityBusy"
	end

	if (client.ixFacilityAction == action and (client.ixFacilityConfirm or 0) > CurTime()) then
		client.ixFacilityAction = nil
		callback()

		return
	end

	client.ixFacilityAction = action
	client.ixFacilityConfirm = CurTime() + CONFIRM_TIME

	local props = 0

	for _, entity in ipairs(ents.FindByClass("prop_*")) do
		if (entity:GetNetVar("Persistent")) then
			props = props + 1
		end
	end

	return "@facilityConfirm", #ents.FindByClass("ix_container"), #ents.FindByClass("ix_safe"),
		#ix.plugin.Get("persistent_corpses").corpses, #ents.FindByClass("ix_item"),
		#ix.plugin.Get("electrical_department").nodes, props, CONFIRM_TIME
end

-- Cleans up the map and loads this data instead of what was on it. What was on it becomes the backup. Inventories of
-- containers, safes and corpses stay in the database, so a backup gets all of its items back too.
function PLUGIN:ReplaceMap(data)
	self.replacement = data
	game.CleanUpMap()
end

-- Everything was saved right before the cleanup, and gets loaded right after this
function PLUGIN:PostCleanupMap()
	local replacement = self.replacement

	if (!replacement) then return end

	self.replacement = nil

	local backup = {}

	for _, key in ipairs(DATA_KEYS) do
		backup[key] = ix.data.Get(key)
	end

	-- one with the date as well, in case the facility is set up more than once
	ix.data.Set(BACKUP, backup)
	ix.data.Set(BACKUP .. os.date("_%Y%m%d_%H%M%S"), backup)

	for _, key in ipairs(DATA_KEYS) do
		local data = replacement[key] or {}

		for _, name in ipairs(KEPT_VALUES[key] or {}) do
			data[name] = (backup[key] or {})[name]
		end

		ix.data.Set(key, data)
	end
end

local function FillContainer(entity, info)
	local container = ix.container.stored[info.model:lower()]

	ix.inventory.New(0, "container:" .. info.model:lower(), function(inventory)
		inventory.vars.isBag = true
		inventory.vars.isContainer = true

		if (!IsValid(entity)) then return end

		entity:SetInventory(inventory)
		entity:SetDisplayName(info.name or container.name)

		for uniqueID, amount in pairs(info.items or {}) do
			inventory:Add(uniqueID, amount)
		end
	end)
end

function PLUGIN:PlaceEntity(info)
	if (info.model and !util.IsValidModel(info.model)) then return end

	local entity = ents.Create(info.class)

	if (!IsValid(entity)) then return end

	if (info.class == "prop_physics") then
		entity:SetModel(info.model)
	end

	entity:SetPos(info.pos)
	entity:SetAngles(info.angles)
	entity:Spawn()
	entity:Activate()
	entity:SetSkin(info.skin or 0)

	if (info.class == "ix_container") then
		entity:SetModel(info.model)
		entity:SetSolid(SOLID_VPHYSICS)
		entity:PhysicsInit(SOLID_VPHYSICS)
		FillContainer(entity, info)
	elseif (entity.bElectricalSaved) then
		local values = table.Copy(info.values or {})
		values.Label = info.label or ix.plugin.Get("electrical_department"):GetNewName(entity)

		if (info.bCharged) then
			values.Charge = ix.config.Get("electricalBatteryCapacity")
		end

		entity:LoadSavedValues(values)
	elseif (info.label and entity.SetLabel) then
		entity:SetLabel(info.label)
	end

	if (info.zone) then
		entity:SetZone(info.zone)
	end

	if (info.diskette) then
		entity:SetStoredDiskette({id = info.diskette, data = {}})
	end

	if (info.class == "ix_rationdispenser") then
		entity:SetEnabled(true)
	end

	if (info.noCollide) then
		entity:SetCollisionGroup(COLLISION_GROUP_WORLD)
	end

	local physics = entity:GetPhysicsObject()

	if (IsValid(physics) and !entity.bMovable) then
		physics:EnableMotion(false)
	end

	if (info.persist) then
		local persistence = ix.plugin.Get("persistence")

		persistence.stored[#persistence.stored + 1] = entity
		entity:SetNetVar("Persistent", true)
	end

	return entity
end

function PLUGIN:SetupFacility(client)
	self.bBusy = true
	client:NotifyLocalized("facilityStarted")
	ix.log.Add(client, "facilitySetup", "cleared the map and set up the facility")

	-- not while the command is still running
	timer.Simple(0, function()
		self:ReplaceMap({})

		local bHydroponics = ix.plugin.Get("food_department"):IsHydroponics()
		local placed, missing = {}, 0
		local count, current = 0, 0

		timer.Create("ixFacilitySetup", STEP_TIME, math.ceil(#self.layout / BATCH), function()
			for _ = 1, BATCH do
				current = current + 1

				local info = self.layout[current]

				if (!info) then break end
				if (info.hydroponics != nil and info.hydroponics != bHydroponics) then continue end

				-- one that errors shouldn't stop all others
				ProtectedCall(function()
					placed[current] = self:PlaceEntity(info)
				end)

				if (IsValid(placed[current])) then
					count = count + 1
				else
					missing = missing + 1
					ErrorNoHalt(string.format("[Facility Setup] Could not place %s %s\n", info.class, info.model or ""))
				end
			end

			if (current >= #self.layout) then
				self:FinishSetup(client, placed, count, missing)
			end
		end)
	end)
end

function PLUGIN:FinishSetup(client, placed, count, missing)
	local electrical = ix.plugin.Get("electrical_department")

	for _, tank in ipairs(ents.FindByClass("ix_gas_storage")) do
		electrical:ConnectTank(tank)
	end

	for _, wire in ipairs(self.wireLayout) do
		local from, to = placed[wire.from], placed[wire.to]

		if (IsValid(from) and IsValid(to)) then
			electrical:AddWire(from, to, wire.points)
		end
	end

	-- the inventories of the containers have to exist before they can be saved
	timer.Simple(3, function()
		self.bBusy = nil
		hook.SafeRun("SaveData")

		if (!IsValid(client)) then return end

		client:NotifyLocalized("facilityFinished", count)

		if (missing > 0) then
			client:NotifyLocalized("facilityMissing", missing)
		end
	end)
end

function PLUGIN:RestoreFacility(client)
	self.bBusy = true
	ix.log.Add(client, "facilitySetup", "brought back what was on the map before the facility setup")

	timer.Simple(0, function()
		self:ReplaceMap(self:GetBackup())
		self.bBusy = nil

		if (IsValid(client)) then
			client:NotifyLocalized("facilityRestored")
		end
	end)
end
