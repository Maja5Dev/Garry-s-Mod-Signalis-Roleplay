local PLUGIN = PLUGIN

-- the cigarette weapon counts up to this while someone inhales
local FULL_DRAG = 50

-- dependence goes from 0 to 100 and is saved on the character
local DEPENDENCE_PER_DRAG = 0.7
local DEPENDENCE_DECAY = 0.02 -- every tick, about 7 per hour
local ADDICTED_FROM = 40
local ADDICTED_UNTIL = 15

-- craving also goes from 0 to 100, only while addicted
local CRAVING_PER_DRAG = 15
local WITHDRAWAL_FROM = 30

local SANITY_PER_DRAG = 0.5
local PANIC_PER_DRAG = 12

local TICK = 10

local plymeta = FindMetaTable("Player")

local function isActive()
	return plymeta.KAHS_SetStatusLevel != nil and ix.config.Get("AdvancedHealingSystemEnabled", true) and ix.config.Get("smokingAddiction", true)
end

local function updateStatuses(client)
	local nicotine = client.ixNicotine

	if !nicotine.addicted then
		if client:GetHealthStatusByName("nicotine_addiction") then
			client:RemoveHealthStatus("nicotine_addiction")
		end

		client:KAHS_SetStatusLevel("nicotine_withdrawal", 0)
		return
	end

	if !client:GetHealthStatusByName("nicotine_addiction") then
		client:GiveHealthStatus("nicotine_addiction", nil, nil, nil, {"smokingReasonAddicted"})
	end

	local level = math.max(nicotine.craving - WITHDRAWAL_FROM, 0) / (100 - WITHDRAWAL_FROM) * 100

	if level > 0 and !client:GetHealthStatusByName("nicotine_withdrawal") then
		client:GiveHealthStatus("nicotine_withdrawal", level, nil, nil, {"smokingReasonCraving"})
	else
		client:KAHS_SetStatusLevel("nicotine_withdrawal", level)
	end
end

-- ran by the cigarette weapon when they breathe out
function PLUGIN:PlayerSmoked(client, weapon, count)
	if !client:GetCharacter() or !client:Alive() then return end

	local amount = math.Clamp(count / FULL_DRAG, 0, 1)

	if client.AddSanity then
		client:AddSanity(SANITY_PER_DRAG * amount)
	end

	if client.AddPanic then
		client:AddPanic(-PANIC_PER_DRAG * amount)
	end

	local nicotine = client.ixNicotine

	if nicotine and isActive() then
		-- the first ones are hard to get down
		if nicotine.level < 5 and math.random() < 0.3 * amount then
			KAHS_Cough(client)
		end

		nicotine.level = math.min(nicotine.level + DEPENDENCE_PER_DRAG * amount * ix.config.Get("smokingAddictionSpeed", 1), 100)
		nicotine.craving = math.max(nicotine.craving - CRAVING_PER_DRAG * amount, 0)
		nicotine.addicted = nicotine.addicted or nicotine.level >= ADDICTED_FROM

		updateStatuses(client)
	end

	local item = weapon.ixItem
	if !item or !self:GetDragsLeft(item) then return end

	item:SetData("burned", math.Round(item:GetData("burned", 0) + amount, 2))

	if self:GetDragsLeft(item) > 0 then return end

	-- this can run while the weapon is being put away or removed
	timer.Simple(0, function()
		if !IsValid(client) or !client:GetCharacter() or !ix.item.instances[item.id] then return end

		if item:GetData("equip") then
			item:Unequip(client, false, true)
		else
			item:Remove()
		end

		client:NotifyLocalized("smokingBurned")
	end)
end

timer.Create("ixNicotineThink", TICK, 0, function()
	if !plymeta.KAHS_SetStatusLevel then return end

	local bActive = isActive()

	for _, client in ipairs(player.GetAll()) do
		local nicotine = client.ixNicotine

		if !nicotine or !client:Alive() or !client:GetCharacter() then continue end

		if !bActive then
			client:RemoveHealthStatusIfPresent("nicotine_addiction")
			client:RemoveHealthStatusIfPresent("nicotine_withdrawal")
			continue
		end

		if nicotine.level <= 0 then continue end

		nicotine.level = math.max(nicotine.level - DEPENDENCE_DECAY, 0)

		if nicotine.level < ADDICTED_UNTIL then
			nicotine.addicted = nil
		end

		if nicotine.addicted then
			nicotine.craving = math.min(nicotine.craving + 100 * TICK / (ix.config.Get("smokingCravingTime", 40) * 60), 100)
		else
			nicotine.craving = 0
		end

		if nicotine.craving > 60 and client.AddSanity then
			client:AddSanity(-0.15)
		end

		updateStatuses(client)
	end
end)

function plymeta:RemoveHealthStatusIfPresent(statusName)
	if self:GetHealthStatusByName(statusName) then
		self:RemoveHealthStatus(statusName)
	end
end

function PLUGIN:PlayerLoadedCharacter(client, character)
	local saved = character:GetData("nicotine", {})

	client.ixNicotine = {
		level = saved.level or 0,
		craving = saved.craving or 0,
		addicted = saved.addicted
	}
end

function PLUGIN:CharacterPreSave(character)
	local client = character:GetPlayer()

	if !IsValid(client) or client:GetCharacter() != character or !client.ixNicotine then return end

	local nicotine = client.ixNicotine

	character:SetData("nicotine", nicotine.level > 0 and {
		level = math.Round(nicotine.level, 2),
		craving = math.Round(nicotine.craving, 1),
		addicted = nicotine.addicted
	} or nil, true)
end
