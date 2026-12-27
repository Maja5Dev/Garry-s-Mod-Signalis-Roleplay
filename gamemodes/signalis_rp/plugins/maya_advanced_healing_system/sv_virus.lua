
-- catching and spreading the virus status, replaces the old infection system plugin
-- while it's dormant they already spread it, but have no symptoms and don't know about it

local plymeta = FindMetaTable("Player")

-- percent of people that never get symptoms, they only carry it
local KAHS_VIRUS_CARRIERS = 15
-- distance and percent chance to catch it from someone's cough / from standing next to them
local KAHS_VIRUS_COUGH_DIST, KAHS_VIRUS_COUGH_CHANCE = 120, 15
local KAHS_VIRUS_CLOSE_DIST, KAHS_VIRUS_CLOSE_CHANCE = 80, 2

local function wearsGasmask(ply)
    for _, item in pairs(ply:GetCharacter():GetInventory():GetItems()) do
        if item.uniqueID == "gasmask" and item:GetData("equip") then
            return true
        end
    end

    return false
end

function plymeta:KAHS_CanCatchVirus()
    local character = self:GetCharacter()

    if !character or !self:Alive() or self:Team() == TEAM_SPECTATOR or self:GetMoveType() == MOVETYPE_NOCLIP then return false end
    if !KAHS_IsStatusAllowed("virus") or self:KAHS_IsImmune() or self:GetHealthStatusByName("virus") then return false end

    -- recovered from it not long ago
    return character:GetData("kahsVirusImmune", 0) < os.time() and !wearsGasmask(self)
end

-- source is who they got it from, nil if it came out of nowhere
function plymeta:KAHS_CatchVirus(source)
    if !self:KAHS_CanCatchVirus() then return end

    local incubation = ix.config.Get("AdvancedHealingSystemVirusIncubation", 5) * 60
    local carrier = math.random(1, 100) <= KAHS_VIRUS_CARRIERS
    local hStatus = self:GiveHealthStatus("virus")

    hStatus.dormant = true
    hStatus.stopsIn = hStatus.stopsIn + incubation
    -- carriers never wake it up
    hStatus.wakesAt = !carrier and CurTime() + incubation or nil

    ix.log.Add(self, "kahs", self:Nick() .. " caught a virus" .. (source and " from " .. source:Nick() or "") .. (carrier and " (no symptoms)" or ""))
end

-- can't catch it again for a while, or it would go around the same few people forever
function plymeta:KAHS_RecoverFromVirus()
    local minutes = ix.config.Get("AdvancedHealingSystemVirusImmunity", 60)

    if minutes > 0 then
        self:GetCharacter():SetData("kahsVirusImmune", os.time() + minutes * 60)
    end
end

local function spreadVirus(ply, distance, chance)
    chance = chance * ix.config.Get("AdvancedHealingSystemVirusSpread", 1)

    if chance <= 0 or !ply:GetCharacter() or !ply:GetHealthStatusByName("virus") or wearsGasmask(ply) then return end

    for _, v in ipairs(player.GetAll()) do
        if v != ply and v:GetPos():DistToSqr(ply:GetPos()) < distance * distance and math.Rand(0, 100) < chance * KAHS_GetTraitMultiplier(v, "virus")
        and v:KAHS_CanCatchVirus() and ply:VisibleVec(v:WorldSpaceCenter()) then
            v:KAHS_CatchVirus(ply)
        end
    end
end

function KAHS_CoughVirus(ply)
    spreadVirus(ply, KAHS_VIRUS_COUGH_DIST, KAHS_VIRUS_COUGH_CHANCE)
end

timer.Create("KAHS_VirusSpread", 10, 0, function()
    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

    for _, v in ipairs(player.GetAll()) do
        if !v:Alive() then continue end

        local hStatus = v:GetHealthStatusByName("virus")
        if !hStatus then continue end

        if hStatus.dormant and hStatus.wakesAt and hStatus.wakesAt < CurTime() then
            hStatus.dormant = nil
            hStatus.wakesAt = nil

            v:KAHS_AddReason({"kahsReasonVirus"}, "virus")
            v:KAHS_QueueUpdate()
        end

        spreadVirus(v, KAHS_VIRUS_CLOSE_DIST, KAHS_VIRUS_CLOSE_CHANCE)
    end
end)

-- someone catches it out of nowhere, the config is the chance per hour so turn it into one per minute
timer.Create("KAHS_VirusRandom", 60, 0, function()
    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

    local hourly = ix.config.Get("AdvancedHealingSystemVirusChance", 2) / 100
    if hourly <= 0 then return end

    local chance = 1 - (1 - hourly) ^ (1 / 60)

    for _, v in ipairs(player.GetAll()) do
        if math.Rand(0, 1) < chance * KAHS_GetTraitMultiplier(v, "virus") then
            v:KAHS_CatchVirus()
        end
    end
end)
