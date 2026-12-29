
ITEM.name = "Noisemaker"
ITEM.model = Model("models/props_lab/reciever01d.mdl")
ITEM.description = "An alarm wired to a timer. Set it, leave it somewhere and be elsewhere when it goes off. Pick it up to turn it off."
ITEM.skin = 0

ITEM.weight = 0.4

local ALARM_SOUND = "ambient/alarms/klaxon1.wav"
local ALARM_INTERVAL = 1.1
local ALARM_REPEATS = 14

local delays = {10, 30, 60, 120, 300}

ITEM.functions.SetAlarm = {
	name = "Set the timer",
	icon = "icon16/clock.png",
	isMulti = true,
	multiOptions = function(item, client)
		local options = {}

		for _, delay in ipairs(delays) do
			table.insert(options, {name = delay .. " seconds", data = {delay = delay}})
		end

		return options
	end,
	OnRun = function(item, data)
		local client = item.player
		local delay = istable(data) and data.delay

		-- clicking the menu itself sends no time
		if !table.HasValue(delays, delay) then return false end

		local entity, fault = item:Transfer(nil, nil, nil, client)

		if !entity or !IsValid(entity) then
			client:NotifyLocalized(fault or "unknownError")
			return false
		end

		entity:EmitSound("buttons/button17.wav", 55)

		-- picking it up removes the entity, which stops everything
		timer.Simple(delay, function()
			if !IsValid(entity) then return end

			entity:EmitSound(ALARM_SOUND, 95, 130)

			timer.Create("ixNoisemaker" .. entity:EntIndex(), ALARM_INTERVAL, ALARM_REPEATS - 1, function()
				if IsValid(entity) then
					entity:EmitSound(ALARM_SOUND, 95, 130)
				end
			end)
		end)

		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and IsValid(item.player) and hook.Run("CanPlayerDropItem", item.player, item) != false
	end
}
