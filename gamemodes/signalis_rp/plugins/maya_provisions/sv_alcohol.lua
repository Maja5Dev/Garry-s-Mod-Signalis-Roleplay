local PLUGIN = PLUGIN

-- how drunk someone is goes from 0 to 100, a drink adds its ITEM.alcoholStrength
local POISONED_FROM = 90
local PASS_OUT_TIME = 30

-- they get a hangover if they were at least this drunk
local HANGOVER_FROM = 40
local HANGOVER_PER_DRINK = 12 -- taken off by water, tea and so on

-- dependence also goes from 0 to 100 and is saved on the character
local DEPENDENCE_PER_STRENGTH = 0.2
local DEPENDENCE_DECAY = 0.02 -- every tick, about 7 per hour
local ADDICTED_FROM = 50
local ADDICTED_UNTIL = 20
local WITHDRAWAL_FROM = 30

local TICK = 10

local plymeta = FindMetaTable("Player")

local function isActive()
	return plymeta.KAHS_SetStatusLevel != nil and ix.config.Get("AdvancedHealingSystemEnabled", true) and ix.config.Get("alcoholEnabled", true)
end

-- moves a status, with a reason in chat when it's new
local function setStatus(client, statusName, level, reason)
	if level >= 1 and !client:GetHealthStatusByName(statusName) then
		client:GiveHealthStatus(statusName, level, nil, nil, {reason})
	else
		client:KAHS_SetStatusLevel(statusName, level >= 1 and level or 0)
	end
end

local function removeStatus(client, statusName)
	if client:GetHealthStatusByName(statusName) then
		client:RemoveHealthStatus(statusName)
	end
end

local function updateStatuses(client)
	local alcohol = client.ixAlcohol

	setStatus(client, "drunk", alcohol.level, "provReasonDrunk")

	if !alcohol.addicted then
		removeStatus(client, "alcohol_addiction")
		removeStatus(client, "alcohol_withdrawal")
		return
	end

	if !client:GetHealthStatusByName("alcohol_addiction") then
		client:GiveHealthStatus("alcohol_addiction", nil, nil, nil, {"provReasonAddicted"})
	end

	setStatus(client, "alcohol_withdrawal", math.max(alcohol.craving - WITHDRAWAL_FROM, 0) / (100 - WITHDRAWAL_FROM) * 100, "provReasonCraving")
end

local function passOut(client)
	if client.kahsDowned or client:KAHS_IsImmune() or IsValid(client.ixRagdoll) then return end
	if client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP then return end

	client:NotifyLocalized("provPassedOut")
	client:SetRagdolled(true, PASS_OUT_TIME)
end

-- ran by the drinkable item base
function PLUGIN:PlayerDrank(client, item)
	local alcohol = client.ixAlcohol
	if !alcohol or !isActive() then return end

	if !item.alcoholic then
		local hangover = client:KAHS_GetStatusLevel("hangover")

		if hangover > 0 and item.addThirst < 0 then
			client:KAHS_SetStatusLevel("hangover", hangover - HANGOVER_PER_DRINK)
		end

		return
	end

	local strength = (item.alcoholStrength or 10) * ix.config.Get("alcoholStrength", 1)

	if client:IsReplika() then
		strength = strength * ix.config.Get("alcoholReplikaStrength", 0.5)
	end

	if strength > 0 then
		alcohol.level = math.min(alcohol.level + strength, 100)
		alcohol.peak = math.max(alcohol.peak, alcohol.level)
		alcohol.craving = 0

		-- another drink pushes the hangover away until later
		client:KAHS_SetStatusLevel("hangover", 0)

		if ix.config.Get("alcoholAddiction", true) then
			alcohol.dependence = math.min(alcohol.dependence + strength * DEPENDENCE_PER_STRENGTH, 100)
			alcohol.addicted = alcohol.addicted or alcohol.dependence >= ADDICTED_FROM
		end

		if client.AddPanic then
			client:AddPanic(-strength)
		end

		updateStatuses(client)

		if alcohol.level >= POISONED_FROM then
			client:GiveHealthStatus("alcohol_poisoning", nil, nil, nil, {"provReasonTooMuch"})
		end

		if alcohol.level >= 100 then
			passOut(client)
		end
	end

	-- badly distilled moonshine, they only notice after a while
	if item:GetData("bad") then
		client:KAHS_UseHealingItem(client, item.uniqueID, "methanol")
		ix.log.AddRaw(client:Name() .. " drank a bad batch of " .. item.name)
	end
end

local function think(client)
	local alcohol = client.ixAlcohol

	if alcohol.level > 0 then
		alcohol.level = math.max(alcohol.level - 100 * TICK / (ix.config.Get("alcoholSoberTime", 40) * 60), 0)

		if alcohol.level <= 5 then
			if alcohol.peak >= HANGOVER_FROM then
				setStatus(client, "hangover", alcohol.peak, "provReasonHangover")
			end

			alcohol.peak = 0
		end
	else
		local hangover = client:KAHS_GetStatusLevel("hangover")

		if hangover > 0 then
			client:KAHS_SetStatusLevel("hangover", hangover - 100 * TICK / (ix.config.Get("alcoholHangoverTime", 30) * 60))
		end
	end

	alcohol.dependence = math.max(alcohol.dependence - DEPENDENCE_DECAY, 0)

	if alcohol.dependence < ADDICTED_UNTIL or !ix.config.Get("alcoholAddiction", true) then
		alcohol.addicted = nil
	end

	if alcohol.addicted and alcohol.level <= 0 then
		-- a sedative takes the edge off, so go by what's left of the withdrawal
		if alcohol.craving > WITHDRAWAL_FROM then
			local eased = WITHDRAWAL_FROM + client:KAHS_GetStatusLevel("alcohol_withdrawal") / 100 * (100 - WITHDRAWAL_FROM)

			if client:GetHealthStatusByName("alcohol_withdrawal") then
				alcohol.craving = math.min(alcohol.craving, eased)
			end
		end

		alcohol.craving = math.min(alcohol.craving + 100 * TICK / (ix.config.Get("alcoholCravingTime", 60) * 60), 100)

		if alcohol.craving > 60 and client.AddSanity then
			client:AddSanity(-0.15)
		end
	elseif !alcohol.addicted then
		alcohol.craving = 0
	end

	updateStatuses(client)
end

timer.Create("ixAlcoholThink", TICK, 0, function()
	if !plymeta.KAHS_SetStatusLevel then return end

	local bActive = isActive()

	for _, client in ipairs(player.GetAll()) do
		if !client.ixAlcohol or !client:Alive() or !client:GetCharacter() then continue end

		if bActive then
			think(client)
		else
			for _, statusName in ipairs({"drunk", "hangover", "alcohol_addiction", "alcohol_withdrawal"}) do
				removeStatus(client, statusName)
			end
		end
	end
end)

function PLUGIN:PlayerLoadedCharacter(client, character)
	local saved = character:GetData("alcohol", {})

	client.ixAlcohol = {
		level = saved.level or 0,
		peak = saved.peak or 0,
		dependence = saved.dependence or 0,
		craving = saved.craving or 0,
		addicted = saved.addicted
	}
end

function PLUGIN:CharacterPreSave(character)
	local client = character:GetPlayer()

	if !IsValid(client) or client:GetCharacter() != character or !client.ixAlcohol then return end

	local alcohol = client.ixAlcohol

	character:SetData("alcohol", (alcohol.level > 0 or alcohol.dependence > 0) and {
		level = math.Round(alcohol.level, 1),
		peak = math.Round(alcohol.peak, 1),
		dependence = math.Round(alcohol.dependence, 2),
		craving = math.Round(alcohol.craving, 1),
		addicted = alcohol.addicted
	} or nil, true)
end

-- they respawn sober, but still dependent
function PLUGIN:PlayerDeath(client)
	if client.ixAlcohol then
		client.ixAlcohol.level = 0
		client.ixAlcohol.peak = 0
	end
end
