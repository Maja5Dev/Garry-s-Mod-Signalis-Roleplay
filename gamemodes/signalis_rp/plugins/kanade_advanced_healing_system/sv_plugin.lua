util.AddNetworkString("kahs_viewHealthMenu")
util.AddNetworkString("kahs_heal")
util.AddNetworkString("kahs_add_status")
util.AddNetworkString("kahs_remove_status")
util.AddNetworkString("kahs_sync")

local plymeta = FindMetaTable("Player")

-- how close you need to be to examine/treat someone
local KAHS_REACH = 100 * 100
-- how far you can move before a treatment gets interrupted
local KAHS_TREAT_MOVE = 32 * 32

ix.log.AddType("kahs", function(client, logText)
    return logText
end, FLAG_NORMAL)

local function canChangeStatuses(ply, target)
    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return false end
    if !IsValid(target) or !target:IsPlayer() then return false end
    if ply:IsStaff() then return true end

    -- players can only touch their own statuses
    return ix.config.Get("AdvancedHealingSystemPlayersControl", false) and ply == target
end

local function canReach(ply, target)
    if !IsValid(target) or !target:IsPlayer() or !target:Alive() then return false end

    return ply == target or ply:GetPos():DistToSqr(target:GetPos()) < KAHS_REACH
end

local function actionDelay(ply)
    if ply:IsStaff() then return false end

    if isnumber(ply.kahsActionDelay) and ply.kahsActionDelay > CurTime() then
        ply:NotifyLocalized("kahsActionDelay")
        return true
    end

    ply.kahsActionDelay = CurTime() + 2
    return false
end

-- lying down with /CharFallOver, from the sleep plugin
local function isSleeping(ply)
    return ply.IsSleeping and ply:IsSleeping()
end

local function sendHealthMenu(ply, target)
    net.Start("kahs_viewHealthMenu")
        net.WriteTable(target:GetHealthStatus())
        net.WriteEntity(target)
    net.Send(ply)
end

function KAHS_GetMedicament(item_name)
    for medication_parentclass, v in pairs(SH_KAHS_MEDICAMENTS) do
        if v.items and table.HasValue(v.items, item_name) then
            return medication_parentclass
        end
    end
end

net.Receive("kahs_remove_status", function(len, ply)
    local statusName = net.ReadString()
    local target = net.ReadEntity()

    if !canChangeStatuses(ply, target) then
        ply:NotifyLocalized("cmdHealthStatusError")
        return
    end

    local status = SH_KAHS_HEALTH_STATUSES[statusName]
    if !status or actionDelay(ply) then return end

    target:RemoveHealthStatus(statusName)
    ply:NotifyLocalized("kahsStatusRemoved", status.name)
    if ply != target then
        target:NotifyLocalized("kahsStatusRemoved", status.name)
    end

    ix.log.Add(ply, "kahs", ply:Nick() .. " removed status " .. statusName .. " from " .. target:Nick())

    sendHealthMenu(ply, target)
end)

net.Receive("kahs_add_status", function(len, ply)
    local statusName = net.ReadString()
    local target = net.ReadEntity()

    if !canChangeStatuses(ply, target) then
        ply:NotifyLocalized("cmdHealthStatusError")
        return
    end

    local status = SH_KAHS_HEALTH_STATUSES[statusName]
    if !status or actionDelay(ply) then return end

    target:GiveHealthStatus(statusName)
    ply:NotifyLocalized("kahsStatusAdded", status.name)
    if ply != target then
        target:NotifyLocalized("kahsStatusAdded", status.name)
    end

    ix.log.Add(ply, "kahs", ply:Nick() .. " added status " .. statusName .. " to " .. target:Nick())

    sendHealthMenu(ply, target)
end)

local function worsenCheck(ply, worsens)
    for _, statusName in ipairs(worsens) do
        local hStatus = ply:GetHealthStatusByName(statusName)

        if hStatus then
            -- If they already have the status it worsens, prolong it by 20%
            if hStatus.stopsIn then
                hStatus.stopsIn = CurTime() + (hStatus.stopsIn - CurTime()) * 1.2
            end

            -- second time it gets worse it turns into the next stage
            local develops_into = SH_KAHS_HEALTH_STATUSES[statusName].develops_into
            if develops_into and hStatus.worsened_already then
                ply:GiveHealthStatus(develops_into)
            end

            hStatus.worsened_already = true
        else
            ply:GiveHealthStatus(statusName)
        end
    end
end

-- the most serious status this medicine works on, full heals first
function plymeta:KAHS_FindTreatable(medication_parentclass)
    local best, bestHeals, bestRank

    for _, hStatus in ipairs(self:GetHealthStatus()) do
        local statusTab = SH_KAHS_HEALTH_STATUSES[hStatus.name]
        local heals = statusTab.healed_by and table.HasValue(statusTab.healed_by, medication_parentclass)
        local reduces = statusTab.reduced_by and table.HasValue(statusTab.reduced_by, medication_parentclass)

        if heals or reduces then
            local rank = (statusTab.serious or 4) + (heals and 0 or 0.5)

            if !best or rank < bestRank then
                best, bestHeals, bestRank = hStatus, heals, rank
            end
        end
    end

    return best, bestHeals
end

-- whether using it would do anything, wrong body for the item counts too
function plymeta:KAHS_CanUseHealingItem(medication_parentclass)
    local medicament = SH_KAHS_MEDICAMENTS[medication_parentclass]
    local isReplika = self:IsReplika()

    if (isReplika and medicament.replika_can_use == false) or (!isReplika and medicament.replika_only) then
        return true
    end

    return self:KAHS_FindTreatable(medication_parentclass) != nil
end

-- returns true if the item got used up
function plymeta:KAHS_UseHealingItem(activator, item_name, medication_parentclass)
    local medicament = SH_KAHS_MEDICAMENTS[medication_parentclass]
    local isReplika = self:IsReplika()

    -- wrong body for this item, it does harm instead of healing
    if isReplika and medicament.replika_can_use == false then
        activator:NotifyLocalized("kahsReplikaCantUse")
        if isfunction(medicament.replika_on_use) then
            medicament.replika_on_use(self, nil, item_name)
        end
        self:KAHS_QueueUpdate()
        return true
    end

    if !isReplika and medicament.replika_only then
        activator:NotifyLocalized("kahsReplikaOnly")
        if isfunction(medicament.gestalt_on_use) then
            medicament.gestalt_on_use(self, nil, item_name)
        end
        self:KAHS_QueueUpdate()
        return true
    end

    local best, bestHeals = self:KAHS_FindTreatable(medication_parentclass)

    if !best then
        activator:NotifyLocalized("kahsNothingToTreat", medicament.name)
        return false
    end

    local statusTab = SH_KAHS_HEALTH_STATUSES[best.name]

    if bestHeals then
        self:RemoveHealthStatus(best.name)
        activator:NotifyLocalized("kahsHealed", statusTab.name)
    else
        -- shorten what's left by 30%, but by 60 seconds at most
        if best.stopsIn then
            local remaining = best.stopsIn - CurTime()
            best.stopsIn = CurTime() + math.max(remaining * 0.7, remaining - 60)
        else
            -- treated, so it can start healing on its own now
            best.stopsIn = CurTime() + (statusTab.natural_heal_time or 900)
        end

        -- treating a wound stops it from bleeding
        best.bleeding = false

        activator:NotifyLocalized("kahsTreated", statusTab.name)
    end

    if medicament.worsens then
        worsenCheck(self, medicament.worsens)
    end

    self:KAHS_QueueUpdate()
    return true
end

-- treatments take a moment and both people have to hold still, onDone runs when it finishes
function KAHS_StartTreatment(ply, target, medication_parentclass, onDone)
    if ply.kahsTreating then
        ply:NotifyLocalized("kahsAlreadyTreating")
        return false
    end

    local medicament = SH_KAHS_MEDICAMENTS[medication_parentclass]
    local time = (medicament.use_time or 4) * ix.config.Get("AdvancedHealingSystemTreatmentTime", 1)

    if time <= 0 then
        onDone()
        return true
    end

    local plyPos, targetPos = ply:GetPos(), target:GetPos()
    local finish = CurTime() + time
    local timerName = "kahs_treat_" .. ply:EntIndex()

    ply.kahsTreating = true
    ply:SetAction("@kahsTreating", time)
    if target != ply then
        target:SetAction("@kahsBeingTreated", time)
    end

    local function stop(cancelled)
        timer.Remove(timerName)

        if IsValid(ply) then
            ply.kahsTreating = nil

            if cancelled then
                ply:SetAction()
                ply:NotifyLocalized("kahsTreatmentCancelled")
            end
        end

        if cancelled and IsValid(target) and target != ply then
            target:SetAction()
        end
    end

    timer.Create(timerName, 0.1, 0, function()
        if !IsValid(ply) or !IsValid(target) or !ply:Alive() or !target:Alive()
        or ply:GetPos():DistToSqr(plyPos) > KAHS_TREAT_MOVE or target:GetPos():DistToSqr(targetPos) > KAHS_TREAT_MOVE then
            stop(true)
            return
        end

        if CurTime() >= finish then
            stop(false)
            onDone()
        end
    end)

    return true
end

net.Receive("kahs_heal", function(len, ply)
    local medication = net.ReadString()
    local target = net.ReadEntity()

    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end
    if !canReach(ply, target) or actionDelay(ply) then return end

    local character = ply:GetCharacter()
    if !character then return end

    local inventory = character:GetInventory()
    local item = inventory:HasItem(medication)
    local medication_parentclass = KAHS_GetMedicament(medication)

    if item and medication_parentclass then
        KAHS_StartTreatment(ply, target, medication_parentclass, function()
            -- they could have dropped it while treating
            if !ix.item.instances[item.id] or item.invID != inventory:GetID() then return end

            if target:KAHS_UseHealingItem(ply, medication, medication_parentclass) then
                item:Remove()

                ix.log.Add(ply, "kahs", ply:Nick() .. " used " .. medication .. " on " .. target:Nick())
            end
        end)
    end

    -- closes the menu
    net.Start("kahs_heal")
    net.Send(ply)
end)

net.Receive("kahs_viewHealthMenu", function(len, ply)
    local ent = net.ReadEntity()

    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

    if canReach(ply, ent) then
        sendHealthMenu(ply, ent)
    end
end)

-- lua_run Entity(1):GiveHealthStatus("bruises", 100)

function plymeta:GiveHealthStatus(statusName, time, bleeding, infected)
    self.healthStatuses = self.healthStatuses or {}

    local status = SH_KAHS_HEALTH_STATUSES[statusName]

    if !status then
        ErrorNoHalt("KAHS HEALTH STATUS " .. tostring(statusName) .. " NOT FOUND\n")
        return
    end

    local stopsIn
    if time then
        stopsIn = CurTime() + time
    elseif (status.reduced_by and table.HasValue(status.reduced_by, "time")) or (status.healed_by and table.HasValue(status.healed_by, "time")) then
        stopsIn = CurTime() + (status.natural_heal_time * math.Rand(0.8, 1.2))
    end

    -- already has it, refresh instead of stacking a copy
    local existing = self:GetHealthStatusByName(statusName)
    if existing then
        if existing.stopsIn and stopsIn then
            existing.stopsIn = math.max(existing.stopsIn, stopsIn)
        elseif !stopsIn then
            existing.stopsIn = nil
        end

        existing.bleeding = existing.bleeding or (bleeding or status.bleeds == true)
        existing.infected = existing.infected or infected == true

        self:KAHS_QueueUpdate()
        return existing
    end

    local statusTab = {
        name = statusName,
        nextDecay = CurTime() + 1,
        bleeding = status.bleeds == true,
        infected = false,
        stopsIn = stopsIn
    }

    if bleeding != nil then
        statusTab.bleeding = bleeding
    end

    if infected then
        statusTab.infected = infected
    end

    table.insert(self.healthStatuses, statusTab)
    self:KAHS_QueueUpdate()

    return statusTab
end

function plymeta:GetHealthStatus()
    return self.healthStatuses or {}
end

function plymeta:GetHealthStatusByName(statusName)
    for _, v in ipairs(self:GetHealthStatus()) do
        if v.name == statusName then
            return v
        end
    end
end

function plymeta:RemoveHealthStatus(statusName)
    local statuses = self:GetHealthStatus()

    for i = #statuses, 1, -1 do
        if statuses[i].name == statusName then
            table.remove(statuses, i)
        end
    end

    self:KAHS_QueueUpdate()
end

function plymeta:RemoveAllHealthStatuses()
    self.healthStatuses = {}
    self:KAHS_QueueUpdate()
end

-- recalculates the movement/stamina effects and sends the statuses to the owner
function plymeta:KAHS_UpdateEffects()
    local speedMul, staminaMul = 1, 1
    local noSprint, noJump = false, false

    if ix.config.Get("AdvancedHealingSystemEnabled", true) then
        for _, hStatus in ipairs(self:GetHealthStatus()) do
            local stat = SH_KAHS_HEALTH_STATUSES[hStatus.name]

            if !hStatus.stopsIn or hStatus.stopsIn > CurTime() then
                speedMul = speedMul * (stat.speed_mul or 1)
                staminaMul = staminaMul * (stat.stamina_mul or 1)
                noSprint = noSprint or stat.no_sprint == true
                noJump = noJump or stat.no_jump == true
            end
        end
    end

    -- so a pile of small injuries never makes you fully stuck
    local minMul = ix.config.Get("AdvancedHealingSystemMinSpeed", 0.3)
    speedMul = math.max(speedMul, minMul)
    staminaMul = math.max(staminaMul, minMul)

    if self:GetNetVar("kahsSpeed", 1) != speedMul then
        self:SetNetVar("kahsSpeed", speedMul != 1 and speedMul or nil)
    end

    if self:GetNetVar("kahsStamina", 1) != staminaMul then
        self:SetNetVar("kahsStamina", staminaMul != 1 and staminaMul or nil)
    end

    if self:GetNetVar("kahsNoSprint", false) != noSprint then
        self:SetNetVar("kahsNoSprint", noSprint or nil)
    end

    if self:GetNetVar("kahsNoJump", false) != noJump then
        self:SetNetVar("kahsNoJump", noJump or nil)
    end

    net.Start("kahs_sync")
        net.WriteTable(self:GetHealthStatus())
    net.Send(self)
end

-- one damage event gives a bunch of statuses at once, update only once for all of them
function plymeta:KAHS_QueueUpdate()
    timer.Create("kahs_update_" .. self:EntIndex(), 0, 1, function()
        if IsValid(self) then
            self:KAHS_UpdateEffects()
        end
    end)
end

-- statuses are saved on the character, timers keep the time that was left
hook.Add("CharacterPreSave", "KAHS_CharacterPreSave", function(character)
    local client = character:GetPlayer()
    if !IsValid(client) or client:GetCharacter() != character then return end

    local saved = {}

    for _, v in ipairs(client:GetHealthStatus()) do
        if !v.stopsIn or v.stopsIn > CurTime() then
            table.insert(saved, {
                name = v.name,
                remaining = v.stopsIn and math.Round(v.stopsIn - CurTime()),
                bleeding = v.bleeding or nil,
                infected = v.infected or nil,
                worsened = v.worsened_already
            })
        end
    end

    character:SetData("kahsStatuses", #saved > 0 and saved or nil, true)
end)

hook.Add("PlayerLoadedCharacter", "KAHS_PlayerLoadedCharacter", function(ply, character)
    ply.healthStatuses = {}

    for _, v in ipairs(character:GetData("kahsStatuses", {})) do
        -- skip statuses that got removed from the config since
        if SH_KAHS_HEALTH_STATUSES[v.name] then
            table.insert(ply.healthStatuses, {
                name = v.name,
                nextDecay = CurTime() + 1,
                bleeding = v.bleeding == true,
                infected = v.infected == true,
                worsened_already = v.worsened,
                stopsIn = v.remaining and CurTime() + v.remaining
            })
        end
    end

    ply:KAHS_QueueUpdate()
end)

hook.Add("PlayerDeath", "KAHS_PlayerDeath", function(ply)
    ply:RemoveAllHealthStatuses()
end)

-- remember which body part trace attacks hit, PostEntityTakeDamage doesn't get it
hook.Add("ScalePlayerDamage", "KAHS_ScalePlayerDamage", function(ply, hitgroup, dmginfo)
    ply.kahsHitGroup = hitgroup
    ply.kahsHitGroupTime = CurTime()
end)

local function chance(percent)
    return math.random(1, 100) <= percent
end

hook.Add("PostEntityTakeDamage", "KAHS_PostEntityTakeDamage", function(ply, dmginfo, took)
    if !took or !ply:IsPlayer() or !ply:Alive() then return end
    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

    -- damage from the statuses themselves shouldn't make new statuses
    if ply.kahsStatusDamage then return end

    -- only trust the hitgroup if it came from this same hit
    local hitgroup = ply.kahsHitGroupTime == CurTime() and ply.kahsHitGroup or HITGROUP_GENERIC
    local head = hitgroup == HITGROUP_HEAD
    local leg = hitgroup == HITGROUP_LEFTLEG or hitgroup == HITGROUP_RIGHTLEG
    local arm = hitgroup == HITGROUP_LEFTARM or hitgroup == HITGROUP_RIGHTARM
    local limb = leg or arm

    local get_internal_wounds = false
    local get_organ_damage = false
    local get_bruises = false
    local get_lacerations = false

    if dmginfo:GetDamage() > 2 then
        ply:GiveHealthStatus("shock")
    end

    ply:GiveHealthStatus("pain")

    -- fall
    if dmginfo:IsDamageType(DMG_FALL) then
        if math.random(1, 11) < 6 then
            get_bruises = true
        end

        if math.random(1, 10) < 3 then
            get_lacerations = true
        end

        if dmginfo:GetDamage() > 20 and math.random(1, 10) < 4 then
            ply:GiveHealthStatus("broken_leg")
        end
    end

    -- slash
    if dmginfo:IsDamageType(DMG_SLASH) then
        ply:GiveHealthStatus("slash_wounds")

        if math.random(1, 11) < 3 then
            get_bruises = true
        end

        if math.random(1, 10) < 6 then
            get_lacerations = true
        end

        if head and chance(20) then
            ply:GiveHealthStatus("concussion")
        end
    end

    -- blunt damage
    if dmginfo:IsDamageType(DMG_CLUB) or dmginfo:IsDamageType(DMG_BLAST) or dmginfo:IsDamageType(DMG_CRUSH) then
        get_bruises = true

        if !limb and math.random(1, 11) < 3 then
            get_organ_damage = true
        end

        if !limb and math.random(1, 10) < 5 then
            get_internal_wounds = true
        end

        if math.random(1, 10) < 4 then
            get_lacerations = true
        end

        if (head and chance(70)) or (dmginfo:IsDamageType(DMG_BLAST) and chance(30)) then
            ply:GiveHealthStatus("concussion")
        end

        if leg and chance(25) then
            ply:GiveHealthStatus("broken_leg")
        elseif arm and chance(25) then
            ply:GiveHealthStatus("broken_arm")
        end
    end

    -- gun damage
    if dmginfo:IsDamageType(DMG_BULLET) or dmginfo:IsDamageType(DMG_BUCKSHOT) or dmginfo:IsDamageType(DMG_SNIPER) then
        ply:GiveHealthStatus("gunshot_wounds")

        -- limb shots don't reach the organs
        if !limb and math.random(1, 10) < 5 then
            get_organ_damage = true
        end

        if !limb and math.random(1, 10) < 6 then
            get_internal_wounds = true
        end

        if math.random(1, 10) < 5 then
            get_lacerations = true
        end

        if math.random(1, 10) < 3 then
            ply:GiveHealthStatus("retained_bullet")
        end

        if head and chance(50) then
            ply:GiveHealthStatus("concussion")
        elseif leg and chance(30) then
            ply:GiveHealthStatus("broken_leg")
        elseif arm and chance(30) then
            ply:GiveHealthStatus("broken_arm")
        end
    end

    -- burn damage
    if dmginfo:IsDamageType(DMG_ACID) or dmginfo:IsDamageType(DMG_SLOWBURN) or dmginfo:IsDamageType(DMG_PLASMA) or dmginfo:IsDamageType(DMG_BURN) then
        ply:GiveHealthStatus("burn", math.random(100,300))
    end

    -- radiation
    if dmginfo:IsDamageType(DMG_RADIATION) then
        ply:GiveHealthStatus("radiation", math.random(50,200))
    end
    -- nervegas / paralysis
    if dmginfo:IsDamageType(DMG_NERVEGAS) or dmginfo:IsDamageType(DMG_POISON) then
        ply:GiveHealthStatus("nerve_damage", math.random(10,30))
    end
    if dmginfo:IsDamageType(DMG_PARALYZE) then
        ply:GiveHealthStatus("paralysis", math.random(10,30))
    end
    --drown
    if dmginfo:IsDamageType(DMG_DROWN) then
        ply:GiveHealthStatus("oxygen_low", 10)
    end

    -- apply effects
    if get_internal_wounds then
        ply:GiveHealthStatus("internal_wounds")
    end
    if get_organ_damage then
        ply:GiveHealthStatus("organ_damage")
    end
    if get_bruises then
        ply:GiveHealthStatus("bruises")
    end
    if get_lacerations then
        ply:GiveHealthStatus("lacerations")
    end
end)

local next_health_check = 0
hook.Add("Tick", "KAHS_Tick", function()
    if next_health_check > CurTime() then return end
    next_health_check = CurTime() + 0.1

    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

    local lethal = ix.config.Get("AdvancedHealingSystemLethal", false)
    local damageSpeed = ix.config.Get("AdvancedHealingSystemDamageSpeed", 1)
    -- extra seconds taken off each check while sleeping
    local sleepBonus = 0.1 * (ix.config.Get("AdvancedHealingSystemSleepHealRate", 4) - 1)

    for _, v in ipairs(player.GetAll()) do
        if !v:Alive() then continue end

        local statuses = v:GetHealthStatus()
        local sleeping = isSleeping(v)

        -- backwards so removing doesn't skip anything
        for i = #statuses, 1, -1 do
            local hStatus = statuses[i]
            local stat = SH_KAHS_HEALTH_STATUSES[hStatus.name]

            if sleeping and ((stat.reduced_by and table.HasValue(stat.reduced_by, "sleeping")) or (stat.healed_by and table.HasValue(stat.healed_by, "sleeping"))) then
                if hStatus.stopsIn then
                    hStatus.stopsIn = hStatus.stopsIn - sleepBonus
                else
                    hStatus.stopsIn = CurTime() + (stat.natural_heal_time or 900)
                end
            end

            if hStatus.stopsIn and hStatus.stopsIn < CurTime() then
                table.remove(statuses, i)
                v:KAHS_QueueUpdate()
                continue
            end

            -- an untreated bleeding wound makes you lose blood (~5s on average)
            if hStatus.bleeding and math.random(1, 50) == 1 and !v:GetHealthStatusByName("bloodloss") then
                v:GiveHealthStatus("bloodloss")
            end

            -- untreated wounds can get infected (~2min on average)
            if stat.can_get_infected and !hStatus.infected and math.random(1, 1200) == 1 then
                hStatus.infected = true
                v:GiveHealthStatus("infection")
            end

            if stat.health_drop_by and hStatus.nextDecay < CurTime() then
                hStatus.nextDecay = CurTime() + (stat.health_drop_delay / damageSpeed)

                local health = v:Health() - stat.health_drop_by

                if health < 1 and lethal and stat.can_kill then
                    local dmg = DamageInfo()
                    dmg:SetDamage(v:Health())
                    dmg:SetAttacker(v)
                    dmg:SetInflictor(v)
                    dmg:SetDamageType(stat.dmg_type or DMG_GENERIC)

                    v.kahsStatusDamage = true
                    v:TakeDamageInfo(dmg)
                    v.kahsStatusDamage = nil

                    break
                else
                    -- not lethal, stop draining at 6 hp
                    v:SetHealth(math.max(health, math.min(v:Health(), 6)))
                end
            end
        end

        -- the timers move faster while sleeping, keep the client's countdown in step
        if sleeping and (v.kahsNextSleepSync or 0) < CurTime() then
            v.kahsNextSleepSync = CurTime() + 2
            v:KAHS_QueueUpdate()
        end
    end
end)
