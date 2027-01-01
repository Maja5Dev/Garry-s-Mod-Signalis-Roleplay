local PLUGIN = PLUGIN

local STEP = 10 -- seconds between updates
local STATUS = "dirty"
local BATH_TIME = 120 -- seconds, water without a shower takes a lot longer

local GOT_WORSE = {"hygieneGotDirty", "hygieneGotFilthy"}

function PLUGIN:PlayerLoadedCharacter(client, character)
	client.ixDirt = character:GetData("dirt", 0)
	-- the one of their last character
	client:SetNetVar("dirt", nil)
	self:UpdateLook(client)
end

function PLUGIN:CharacterPreSave(character)
	local client = character:GetPlayer()

	if (IsValid(client) and client:GetCharacter() == character and client.ixDirt) then
		character:SetData("dirt", math.Round(client.ixDirt, 1))
	end
end

function PLUGIN:SetDirt(client, dirt)
	client.ixDirt = math.Clamp(dirt, 0, 100)
	self:UpdateLook(client)
end

-- also run regularly, healing and dying take the status away
function PLUGIN:UpdateLook(client)
	local look = 0

	for i, dirt in ipairs(self.looks) do
		if (client.ixDirt >= dirt) then
			look = i
		end
	end

	-- half clean isn't clean, they keep looking dirty until most of it is washed off
	local old = client:GetNetVar("dirt", 0)

	if (look == 0 and old > 0 and client.ixDirt > 10) then
		look = 1
	end

	if (look != old) then
		client:SetNetVar("dirt", look > 0 and look or nil)

		if (look > old) then
			client:NotifyLocalized(GOT_WORSE[look])
		elseif (look == 0) then
			client:NotifyLocalized("hygieneClean")
		end
	end

	if (!client.GiveHealthStatus or !client:Alive()) then return end

	local bNeedsStatus = look > 0 and ix.config.Get("AdvancedHealingSystemEnabled", true)
	local bHasStatus = client:GetHealthStatusByName(STATUS) != nil

	if (bNeedsStatus and !bHasStatus) then
		client:GiveHealthStatus(STATUS, nil, nil, nil, {"hygieneReason"})
	elseif (bHasStatus and !bNeedsStatus) then
		client:RemoveHealthStatus(STATUS)
	end
end

-- called every second by the showers of the maintenance department, cold water cleans too
function PLUGIN:PlayerShowered(client)
	if (!client.ixDirt or client.ixDirt <= 0) then return end

	self:SetDirt(client, client.ixDirt - 100 / ix.config.Get("hygieneShowerTime", 15))
end

timer.Create("ixHygiene", STEP, 0, function()
	local bEnabled = ix.config.Get("hygieneEnabled", true)
	local bGetsDirty = !ix.config.Get("hygieneNeedsShower", true) or #ents.FindByClass("ix_water_shower") > 0
	local gain = 100 * STEP / (ix.config.Get("hygieneTime", 150) * 60)

	for _, client in ipairs(player.GetAll()) do
		if (!client:GetCharacter() or !client.ixDirt) then continue end

		if (!bEnabled) then
			client:SetNetVar("dirt", nil)
			continue
		end

		if (!client:Alive()) then continue end

		if (client:WaterLevel() >= 2) then
			PLUGIN:SetDirt(client, client.ixDirt - 100 * STEP / BATH_TIME)
		elseif (bGetsDirty and ix.plugin.Get("maintenance_department"):CanBeAffected(client)) then
			PLUGIN:SetDirt(client, client.ixDirt + gain)
		else
			PLUGIN:UpdateLook(client)
		end
	end
end)
