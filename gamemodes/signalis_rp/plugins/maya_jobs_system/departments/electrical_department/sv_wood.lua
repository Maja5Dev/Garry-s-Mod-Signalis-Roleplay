local PLUGIN = PLUGIN

-- The wood generator: a fire heats a boiler, and its steam drives a small generator. It can't explode, but someone has to
-- keep bringing it wood and clean out the ash.

local AMBIENT = 20
local FIRE_HEAT = 600 -- how much hotter than that it gets with the draught fully open
local HEAT_TIME = 60 -- seconds, it takes a few times as long to get all the way there
local STEAM_TEMPERATURE = 100 -- there is no steam below this
local FULL_TEMPERATURE = 600 -- and as much as the generator can use from here on

local ASH_PER_PIECE = 100 / 30 -- percent
local ASH_LOSS = 0.5 -- share of the heat that's lost when it's full of ash

local MIN_DRAUGHT = 10
local WOOD = "wood"
local LOAD_TIME, CLEAN_TIME = 3, 8

local SWITCH_SOUND = "buttons/lever7.wav"

-- Moves a wood generator forward in time. Returns "fuel" or "ash" if its fire just went out.
function PLUGIN:StepWoodGenerator(generator, seconds, maxOutput, pieceSeconds)
	local target = AMBIENT

	if (generator.enabled and generator.wood > 0) then
		local clogged = math.max(0, generator.ash - self.woodAshLimit) / (100 - self.woodAshLimit)

		target = AMBIENT + FIRE_HEAT * generator.draught / 100 * (1 - ASH_LOSS * clogged)
	end

	generator.temperature = generator.temperature
		+ (target - generator.temperature) * math.min(1, seconds / HEAT_TIME)
	generator.output = maxOutput * math.Clamp((generator.temperature - STEAM_TEMPERATURE)
		/ (FULL_TEMPERATURE - STEAM_TEMPERATURE), 0, 1)

	if (!generator.enabled) then return end

	local used = pieceSeconds > 0 and math.min(generator.wood, generator.draught / 100 * seconds / pieceSeconds) or 0

	generator.wood = generator.wood - used
	generator.ash = math.min(100, generator.ash + used * ASH_PER_PIECE)

	if (generator.wood <= 0.0001) then
		generator.wood = 0
		generator.enabled = false

		return "fuel"
	elseif (generator.ash >= 100) then
		generator.enabled = false

		return "ash"
	end
end

function PLUGIN:UpdateWoodGenerator(entity, seconds)
	local bFuelUsed = self:IsFuelUsed()
	local generator = {
		enabled = entity:GetEnabled(),
		wood = entity:GetWood(),
		draught = entity:GetDraught(),
		ash = entity:GetAsh(),
		temperature = entity:GetTemperature()
	}

	local result = self:StepWoodGenerator(generator, seconds, ix.config.Get("electricalWoodGeneratorOutput"),
		bFuelUsed and ix.config.Get("electricalWoodTime") * 60 or 0)

	entity:SetEnabled(generator.enabled)
	entity:SetWood(generator.wood)
	entity:SetAsh(generator.ash)
	entity:SetTemperature(generator.temperature)
	entity:SetOutput(generator.output)
	entity:SetFuelPaused(!bFuelUsed)

	if (result) then
		self:Alert(result == "ash" and "powerAlertAsh" or "powerAlertNoFuel", self:GetNodeName(entity))
	end

	return generator.output
end

local generator = {}

function generator.draught(client, entity, value)
	entity:SetDraught(PLUGIN.ToNumber(value, MIN_DRAUGHT, 100) or entity:GetDraught())
end

function generator.toggle(client, entity)
	if (!entity:GetEnabled()) then
		if (entity:GetWood() <= 0) then
			client:NotifyLocalized("powerWoodNoFuel")
			return
		elseif (entity:GetAsh() >= 100) then
			client:NotifyLocalized("powerWoodNeedsCleaning")
			return
		end
	end

	entity:SetEnabled(!entity:GetEnabled())
	entity:EmitSound(SWITCH_SOUND, 75)
end

-- Whole pieces that still fit
local function GetRoom(entity)
	return math.floor(PLUGIN.woodCapacity - entity:GetWood())
end

-- All the wood someone carries, as far as it fits
function generator.addWood(client, entity)
	PLUGIN.DoTimed(client, entity, "powerActionWood", LOAD_TIME, function()
		if (GetRoom(entity) < 1) then
			client:NotifyLocalized("powerWoodFull")
			return false
		end

		return PLUGIN.NeedItem(client, WOOD) != false
	end, function()
		local room, added = GetRoom(entity), 0

		for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
			if (added >= room) then break end

			if (item.uniqueID == WOOD) then
				item:Remove()
				added = added + 1
			end
		end

		entity:SetWood(entity:GetWood() + added)
	end)
end

function generator.cleanAsh(client, entity)
	PLUGIN.DoTimed(client, entity, "powerActionAsh", CLEAN_TIME, function()
		if (entity:GetEnabled()) then
			client:NotifyLocalized("powerWoodBurning")
			return false
		elseif (entity:GetTemperature() > PLUGIN.serviceTemperature) then
			client:NotifyLocalized("powerWoodHot", PLUGIN.serviceTemperature)
			return false
		end

		return entity:GetAsh() > 0
	end, function()
		entity:SetAsh(0)
	end)
end

PLUGIN.actions.ix_wood_generator = generator
