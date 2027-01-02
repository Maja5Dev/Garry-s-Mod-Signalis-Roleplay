util.AddNetworkString("kahs_viewHealthMenu")
util.AddNetworkString("kahs_heal")
util.AddNetworkString("kahs_add_status")
util.AddNetworkString("kahs_remove_status")
util.AddNetworkString("kahs_sync")
util.AddNetworkString("kahs_reasons")
util.AddNetworkString("kahs_diagnose")

local plymeta = FindMetaTable("Player")

-- how close you need to be to examine/treat someone
local KAHS_REACH = 100 * 100
-- how far you can move before a treatment gets interrupted
local KAHS_TREAT_MOVE = 32 * 32
-- how close someone has to be to count as company
local KAHS_COMPANY_RANGE = 250 * 250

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
    -- being downed isn't restful
    return ply.IsSleeping and ply:IsSleeping() and !ply.kahsDowned
end

-- someone awake nearby, checked once a second
local function hasCompany(ply)
    if (ply.kahsNextCompanyCheck or 0) > CurTime() then return ply.kahsHasCompany end

    ply.kahsNextCompanyCheck = CurTime() + 1
    ply.kahsHasCompany = false

    for _, other in ipairs(player.GetAll()) do
        -- hidden ones are staff in observer or ragdolled
        if other != ply and other:Alive() and other:GetCharacter() and !other:GetNoDraw() and !IsValid(other.ixRagdoll)
        and other:GetPos():DistToSqr(ply:GetPos()) < KAHS_COMPANY_RANGE then
            ply.kahsHasCompany = true
            break
        end
    end

    return ply.kahsHasCompany
end

-- whether viewer can tell what this status on target really is
function plymeta:KAHS_CanIdentify(target, hStatus)
    if hStatus.diagnosed then return true end

    -- your own body you know from experience or training, others only show what everyone knows
    if self == target then
        return KAHS_KnowsStatus(self, hStatus.name)
    end

    return SH_KAHS_HEALTH_STATUSES[hStatus.name].known == true or !ix.config.Get("AdvancedHealingSystemHiddenStatuses", true)
end

-- the name viewer would use for it, the symptom if they can't tell
function plymeta:KAHS_GetStatusName(target, hStatus)
    local status = SH_KAHS_HEALTH_STATUSES[hStatus.name]

    if self:KAHS_CanIdentify(target, hStatus) then
        return status.name
    end

    return status.symptom or status.name
end

-- copies of target's statuses marked with what viewer can identify, sent instead of the real ones
function KAHS_GetStatusesFor(viewer, target)
    local statuses = {}

    for _, v in ipairs(target:GetHealthStatus()) do
        -- nobody can tell until a diagnosis finds it
        if v.dormant and !v.diagnosed then continue end
        -- too little of it to notice
        if v.level and v.level < 1 then continue end

        local copy = table.Copy(v)
        copy.identified = viewer:KAHS_CanIdentify(target, v)
        copy.level = v.level and math.floor(v.level)

        table.insert(statuses, copy)
    end

    return statuses
end

-- they know it for good now, also next time they get it
function plymeta:KAHS_LearnStatus(statusName)
    local character = self:GetCharacter()
    if !character or SH_KAHS_HEALTH_STATUSES[statusName].known then return end

    local known = table.Copy(character:GetData("kahsKnown", {}))
    if known[statusName] then return end

    known[statusName] = true
    character:SetData("kahsKnown", known)
end

local function sendHealthMenu(ply, target)
    net.Start("kahs_viewHealthMenu")
        net.WriteTable(KAHS_GetStatusesFor(ply, target))
        net.WriteEntity(target)
    net.Send(ply)
end

-- how long a status takes to heal on its own, scaled by the HealTime config and ply's traits
function KAHS_HealTime(status, ply)
    return (status.natural_heal_time or 900) * ix.config.Get("AdvancedHealingSystemHealTime", 1) * KAHS_GetTraitMultiplier(ply, "heal_time")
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

    local hStatus = target:GetHealthStatusByName(statusName)
    -- the patient is told what they would call it
    local targetName = hStatus and target:KAHS_GetStatusName(target, hStatus) or status.name

    target:RemoveHealthStatus(statusName)
    -- only staff can change other people's statuses, anyone else is the patient
    ply:NotifyLocalized("kahsStatusRemoved", ply:IsStaff() and status.name or targetName)
    if ply != target then
        target:NotifyLocalized("kahsStatusRemoved", targetName)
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

    if !KAHS_IsStatusAllowed(statusName) then
        ply:NotifyLocalized("kahsStatusDisabled", status.name)
        return
    end

    if target:KAHS_IsImmune() then
        ply:NotifyLocalized("kahsIsImmune", target:Nick())
        return
    end

    local hStatus = target:GiveHealthStatus(statusName)

    -- they picked it themselves, so they know what it is
    if hStatus and ply == target then
        hStatus.diagnosed = true
    end

    ply:NotifyLocalized("kahsStatusAdded", status.name)
    if ply != target and hStatus then
        target:NotifyLocalized("kahsStatusAdded", target:KAHS_GetStatusName(target, hStatus))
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
                -- status keys in reasons get turned into whatever the player calls them, see cl_plugin
                ply:GiveHealthStatus(develops_into, nil, nil, nil, {"kahsReasonWorsened", statusName})
            end

            hStatus.worsened_already = true
        else
            ply:GiveHealthStatus(statusName, nil, nil, nil, {"kahsReasonMedicine"})
        end
    end
end

-- every status this medicine works on, most serious first, full heals before eases
function plymeta:KAHS_FindTreatable(medication_parentclass)
    local found = {}

    for _, hStatus in ipairs(self:GetHealthStatus()) do
        local statusTab = SH_KAHS_HEALTH_STATUSES[hStatus.name]
        local heals = statusTab.healed_by and table.HasValue(statusTab.healed_by, medication_parentclass)
        local reduces = statusTab.reduced_by and table.HasValue(statusTab.reduced_by, medication_parentclass)

        if (heals or reduces) and (!hStatus.dormant or hStatus.diagnosed) then
            table.insert(found, {
                status = hStatus,
                heals = heals,
                rank = (statusTab.serious or 4) + (heals and 0 or 0.5)
            })
        end
    end

    table.sort(found, function(a, b) return a.rank < b.rank end)

    return found
end

-- whether using it would do anything, wrong body for the item counts too
function plymeta:KAHS_CanUseHealingItem(medication_parentclass)
    local medicament = SH_KAHS_MEDICAMENTS[medication_parentclass]
    local isReplika = self:IsReplika()

    if (isReplika and medicament.replika_can_use == false) or (!isReplika and medicament.replika_only) then
        return true
    end

    -- it always does something
    if medicament.gives or medicament.gives_random then
        return true
    end

    return #self:KAHS_FindTreatable(medication_parentclass) > 0
end

-- seconds of racing heart before an overdose knocks them out
local KAHS_OVERDOSE_DELAY = 1

local function playHeartbeat(ply, delay, beats, pitch)
    local path, pitchMul = KAHS_GetHeartbeatSound()

    timer.Create("kahs_heartbeat_" .. ply:EntIndex(), delay, beats, function()
        if IsValid(ply) and ply:Alive() then
            ply:EmitSound(path, 60, pitch * pitchMul)
        end
    end)
end

-- another dose of a stimulant while the last one still works
local function overdose(ply, statusName)
    local length = ix.config.Get("AdvancedHealingSystemOverdoseTime", 20)
    if length <= 0 then return false end

    playHeartbeat(ply, 0.2, KAHS_OVERDOSE_DELAY / 0.2, 130)
    ply:NotifyLocalized("kahsOverdose")

    timer.Create("kahs_overdose_" .. ply:EntIndex(), KAHS_OVERDOSE_DELAY, 1, function()
        -- the status is gone if they died, switched characters or got it treated in the meantime
        if !IsValid(ply) or !ply:Alive() or !ply:GetHealthStatusByName(statusName) then return end
        if ply.kahsDowned or ply:KAHS_IsImmune() then return end

        -- sitting in a vehicle counts as noclip too, so check that first
        if ply:InVehicle() then
            ply:ExitVehicle()
        elseif ply:GetMoveType() == MOVETYPE_NOCLIP then
            return
        end

        ply:SetRagdolled(true, length)
        ix.log.Add(ply, "kahs", ply:Nick() .. " passed out from a stimulant overdose")
    end)

    return true
end

local function giveCheck(ply, gives)
    for _, statusName in ipairs(gives) do
        local onset = SH_KAHS_HEALTH_STATUSES[statusName].onset
        local existing = ply:GetHealthStatusByName(statusName)

        if !onset then
            local hStatus = ply:GiveHealthStatus(statusName, nil, nil, nil, {"kahsReasonMedicine"})

            if hStatus and SH_KAHS_HEALTH_STATUSES[statusName].stimulates and !(existing and overdose(ply, statusName)) then
                playHeartbeat(ply, 0.5, 5, 110)
            end
        elseif !existing then
            -- no symptoms or reason in chat yet, the tick wakes it up
            local hStatus = ply:GiveHealthStatus(statusName)

            if hStatus then
                hStatus.dormant = true
                hStatus.wakesAt = CurTime() + onset * ix.config.Get("AdvancedHealingSystemOnsetTime", 1) * math.Rand(0.8, 1.2)
            end
        elseif !existing.dormant then
            -- another dose undoes the treatment, one that hasn't kicked in yet stays hidden
            ply:GiveHealthStatus(statusName)
        end
    end
end

-- returns true if the item got used up
function plymeta:KAHS_UseHealingItem(activator, item_name, medication_parentclass)
    local medicament = SH_KAHS_MEDICAMENTS[medication_parentclass]
    local isReplika = self:IsReplika()

    -- wrong body for this item, it does harm instead of healing
    if isReplika and medicament.replika_can_use == false then
        activator:NotifyLocalized("kahsReplikaCantUse")
        if isfunction(medicament.replika_on_use) then
            self.kahsReason = {"kahsReasonWrongBody"}
            medicament.replika_on_use(self, nil, item_name)
            self.kahsReason = nil
        end
        self:KAHS_QueueUpdate()
        return true
    end

    if !isReplika and medicament.replika_only then
        activator:NotifyLocalized("kahsReplikaOnly")
        if isfunction(medicament.gestalt_on_use) then
            self.kahsReason = {"kahsReasonWrongBody"}
            medicament.gestalt_on_use(self, nil, item_name)
            self.kahsReason = nil
        end
        self:KAHS_QueueUpdate()
        return true
    end

    local treatable = self:KAHS_FindTreatable(medication_parentclass)

    local revives = self.kahsDowned and medicament.revives

    if #treatable == 0 and !medicament.gives and !medicament.gives_random and !revives then
        -- no medicine name here, the label on the bottle might not be what's inside
        activator:NotifyLocalized("kahsNothingToTreat")
        return false
    end

    -- the medicament's own limit first, then the config, 0 means everything it works on
    local limit = medicament.max_treats or ix.config.Get("AdvancedHealingSystemMaxTreatments", 0)
    local healed, treated = {}, {}

    -- with nothing to treat it only does what it gives
    for i, v in ipairs(treatable) do
        if limit > 0 and i > limit then break end

        local hStatus = v.status
        local statusTab = SH_KAHS_HEALTH_STATUSES[hStatus.name]
        -- whoever treats only hears about what they can tell it is
        local name = activator:KAHS_GetStatusName(self, hStatus)

        if v.heals then
            self:RemoveHealthStatus(hStatus.name)

            if !table.HasValue(healed, name) then
                table.insert(healed, name)
            end
        else
            -- shorten what's left by 30%, but by 60 seconds at most
            if hStatus.level then
                self:KAHS_SetStatusLevel(hStatus.name, hStatus.level - (statusTab.medicine_drop or 10))
            elseif hStatus.stopsIn then
                local remaining = hStatus.stopsIn - CurTime()
                hStatus.stopsIn = CurTime() + math.max(remaining * 0.7, remaining - 60)
            else
                -- treated, so it can start healing on its own now
                hStatus.stopsIn = CurTime() + KAHS_HealTime(statusTab, self)
            end

            -- treating a wound stops it from bleeding
            hStatus.bleeding = false

            -- two unknown statuses can share a symptom, name it once
            if !table.HasValue(treated, name) then
                table.insert(treated, name)
            end
        end
    end

    if #healed > 0 then
        activator:NotifyLocalized("kahsHealed", table.concat(healed, ", "))
    end

    if #treated > 0 then
        activator:NotifyLocalized("kahsTreated", table.concat(treated, ", "))
    end

    -- it can take a while until anything shows, so whoever gave it knows that it worked
    if #treatable == 0 and !revives then
        activator:NotifyLocalized("kahsGiven")
    end

    if medicament.gives then
        giveCheck(self, medicament.gives)
    end

    if medicament.gives_random then
        giveCheck(self, {medicament.gives_random[math.random(#medicament.gives_random)]})
    end

    if medicament.worsens and ix.config.Get("AdvancedHealingSystemSideEffects", true) then
        worsenCheck(self, medicament.worsens)
    end

    if revives then
        self:KAHS_Revive()
        activator:NotifyLocalized("kahsRevived", self:Nick())
    elseif self.kahsDowned then
        activator:NotifyLocalized("kahsStillDowned")
    end

    self:KAHS_QueueUpdate()
    return true
end

-- treatments take a moment and both people have to hold still, onDone runs when it finishes
function KAHS_StartTreatment(ply, target, medication_parentclass, onDone)
    local medicament = SH_KAHS_MEDICAMENTS[medication_parentclass]
    local time = (medicament.use_time or 4) * ix.config.Get("AdvancedHealingSystemTreatmentTime", 1) * KAHS_GetTraitMultiplier(ply, "treat_time")

    return KAHS_StartAction(ply, target, time, "@kahsTreating", "@kahsBeingTreated", onDone)
end

function KAHS_StartAction(ply, target, time, text, targetText, onDone)
    if ply.kahsDowned then
        ply:NotifyLocalized("notNow")
        return false
    end

    if ply.kahsTreating then
        ply:NotifyLocalized("kahsAlreadyTreating")
        return false
    end

    if time <= 0 then
        onDone()
        return true
    end

    local plyPos, targetPos = ply:GetPos(), target:GetPos()
    local finish = CurTime() + time
    local timerName = "kahs_treat_" .. ply:EntIndex()

    ply.kahsTreating = true
    ply:SetAction(text, time)
    if target != ply then
        target:SetAction(targetText, time)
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
        if !IsValid(ply) or !IsValid(target) or !ply:Alive() or !target:Alive() or ply.kahsDowned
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
    -- the exact item, bottles of the same kind can have different labels
    local itemID = net.ReadUInt(32)
    local target = net.ReadEntity()

    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end
    if !canReach(ply, target) or actionDelay(ply) then return end

    local character = ply:GetCharacter()
    if !character then return end

    local inventory = character:GetInventory()
    local item = ix.item.instances[itemID]
    -- in a pocket or bag is fine too
    if !item or !inventory:GetItemByID(itemID) or item:GetData("empty") then return end
    if ix.condition and ix.condition.IsBroken(item) then return end

    local medication = item.uniqueID
    local medication_parentclass = KAHS_GetMedicament(medication)

    if medication_parentclass then
        KAHS_StartTreatment(ply, target, medication_parentclass, function()
            -- they could have dropped it while treating
            if !ix.item.instances[item.id] or !inventory:GetItemByID(item.id) then return end

            -- sanity medicine works without a status to treat
            local onlySanity = item:HelpsSanity(target) and !target:KAHS_CanUseHealingItem(medication_parentclass)

            if onlySanity or target:KAHS_UseHealingItem(ply, medication, medication_parentclass) then
                item:RestoreSanity(target)

                ix.log.Add(ply, "kahs", ply:Nick() .. " used " .. medication .. " (labeled " .. item:GetName() .. ") on " .. target:Nick())

                -- bottles stay behind empty
                if item.UseUp then
                    item:UseUp()
                else
                    item:Remove()
                end
            end
        end)
    end

    -- closes the menu
    net.Start("kahs_heal")
    net.Send(ply)
end)

-- works out every status on target that's within ply's knowledge, the patient learns them for good
function plymeta:KAHS_Diagnose(target, bonus)
    local skill = KAHS_GetMedicalKnowledge(self) + bonus
    local found, missed = {}, 0

    for _, hStatus in ipairs(target:GetHealthStatus()) do
        local status = SH_KAHS_HEALTH_STATUSES[hStatus.name]

        if (!hStatus.stopsIn or hStatus.stopsIn > CurTime()) and !hStatus.diagnosed and !status.known then
            if skill >= (status.diagnose_level or 1) then
                hStatus.diagnosed = true
                target:KAHS_LearnStatus(hStatus.name)

                table.insert(found, status.name)
            elseif !hStatus.dormant then
                missed = missed + 1
            end
        end
    end

    if #found > 0 then
        self:NotifyLocalized("kahsDiagnosisResult", table.concat(found, ", "))

        if self != target then
            target:NotifyLocalized("kahsDiagnosedWith", table.concat(found, ", "))
        end
    end

    if missed > 0 then
        self:NotifyLocalized("kahsDiagnosisMissed", missed)
    elseif #found == 0 then
        self:NotifyLocalized("kahsDiagnosisNothing")
    end

    ix.log.Add(self, "kahs", self:Nick() .. " diagnosed " .. target:Nick() .. " (" .. (#found > 0 and table.concat(found, ", ") or "nothing") .. ", " .. missed .. " missed)")

    target:KAHS_QueueUpdate()
end

net.Receive("kahs_diagnose", function(len, ply)
    local target = net.ReadEntity()

    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end
    if !canReach(ply, target) or actionDelay(ply) then return end

    if !KAHS_CanDiagnose(ply) then
        ply:NotifyLocalized("kahsNoMedicalKnowledge")
        return
    end

    if !KAHS_GetDiagnosticBonus(ply) then
        ply:NotifyLocalized("kahsNeedDiagnosticTool")
        return
    end

    local time = ix.config.Get("AdvancedHealingSystemDiagnoseTime", 5)

    KAHS_StartAction(ply, target, time, "@kahsDiagnosing", "@kahsBeingDiagnosed", function()
        -- they could have dropped the tool while at it
        local bonus = KAHS_GetDiagnosticBonus(ply)
        if !bonus then
            ply:NotifyLocalized("kahsNeedDiagnosticTool")
            return
        end

        ply:KAHS_Diagnose(target, bonus)
        sendHealthMenu(ply, target)
    end)

    -- closes the menu, it opens again with the results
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

-- reason is why they got it, shown in their chat when it's new: {phrase, args...}
-- without one it uses self.kahsReason, set while a hit or medicine is being handled
function plymeta:GiveHealthStatus(statusName, time, bleeding, infected, reason)
    self.healthStatuses = self.healthStatuses or {}

    local status = SH_KAHS_HEALTH_STATUSES[statusName]

    if !status then
        ErrorNoHalt("KAHS HEALTH STATUS " .. tostring(statusName) .. " NOT FOUND\n")
        return
    end

    -- turned off in the config, nothing can give it
    if !KAHS_IsStatusAllowed(statusName) then return end

    -- staff made them immune with /CharHealthImmunity
    if self:KAHS_IsImmune() then return end

    if status.replika_only and !self:IsReplika() then return end

    -- these have a level instead of a time
    local level
    if status.progressive then
        level = math.Clamp(time or status.start_level or 25, 0, 100)
        time = nil
    end

    local stopsIn
    if level then
        stopsIn = nil
    elseif time then
        stopsIn = CurTime() + time
    elseif (status.reduced_by and table.HasValue(status.reduced_by, "time")) or (status.healed_by and table.HasValue(status.healed_by, "time")) then
        stopsIn = CurTime() + KAHS_HealTime(status, self) * math.Rand(0.8, 1.2)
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
        -- given on purpose, so it shows right away
        existing.dormant = nil

        if level then
            existing.level = math.max(existing.level or 0, level)
        end

        self:KAHS_QueueUpdate()
        return existing
    end

    local statusTab = {
        name = statusName,
        nextDecay = CurTime() + 1,
        bleeding = status.bleeds == true,
        infected = false,
        stopsIn = stopsIn,
        level = level
    }

    if bleeding != nil then
        statusTab.bleeding = bleeding
    end

    if infected then
        statusTab.infected = infected
    end

    table.insert(self.healthStatuses, statusTab)

    if status.no_two_handed then
        self:KAHS_LoseGrip()
    end

    reason = reason or self.kahsReason
    if reason then
        self:KAHS_AddReason(reason, statusName)
    end

    self:KAHS_QueueUpdate()

    return statusTab
end

-- statuses with the same reason get grouped into one chat line, sent with the next update
function plymeta:KAHS_AddReason(reason, statusName)
    self.kahsPendingReasons = self.kahsPendingReasons or {}

    local key = table.concat(reason, "|")

    for _, v in ipairs(self.kahsPendingReasons) do
        if v.key == key then
            table.insert(v.statuses, statusName)
            return
        end
    end

    table.insert(self.kahsPendingReasons, {key = key, reason = reason, statuses = {statusName}})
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

-- 0 when they don't have it
function plymeta:KAHS_GetStatusLevel(statusName)
    local hStatus = self:GetHealthStatusByName(statusName)

    return hStatus and hStatus.level or 0
end

-- gives, moves or removes a progressive status
function plymeta:KAHS_SetStatusLevel(statusName, level)
    local hStatus = self:GetHealthStatusByName(statusName)
    level = math.Clamp(level, 0, 100)

    if level <= 0 then
        if hStatus then
            self:RemoveHealthStatus(statusName)
        end

        return
    end

    if !hStatus then
        self:GiveHealthStatus(statusName, level)
        return
    end

    local old = hStatus.level or 0
    local trend = level > old and 1 or level < old and -1 or 0

    hStatus.level = level

    -- only whole steps are worth sending
    if math.floor(old) != math.floor(level) or hStatus.trend != trend then
        hStatus.trend = trend
        self:KAHS_QueueUpdate()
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
    local noSprint, noJump, noTwoHanded = false, false, false

    if ix.config.Get("AdvancedHealingSystemEnabled", true) then
        for _, hStatus in ipairs(self:GetHealthStatus()) do
            local stat = SH_KAHS_HEALTH_STATUSES[hStatus.name]

            if !hStatus.dormant and (!hStatus.stopsIn or hStatus.stopsIn > CurTime()) then
                -- progressive ones only do all of it at 100%
                local strength = stat.progressive and (hStatus.level or 0) / 100 or 1

                speedMul = speedMul * Lerp(strength, 1, stat.speed_mul or 1)
                staminaMul = staminaMul * Lerp(strength, 1, stat.stamina_mul or 1)
                noSprint = noSprint or stat.no_sprint == true
                noJump = noJump or stat.no_jump == true
                noTwoHanded = noTwoHanded or stat.no_two_handed == true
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

    if self:GetNetVar("kahsNoTwoHanded", false) != noTwoHanded then
        self:SetNetVar("kahsNoTwoHanded", noTwoHanded or nil)
    end

    net.Start("kahs_sync")
        net.WriteTable(KAHS_GetStatusesFor(self, self))
    net.Send(self)

    if self.kahsPendingReasons then
        net.Start("kahs_reasons")
            net.WriteTable(self.kahsPendingReasons)
        net.Send(self)

        self.kahsPendingReasons = nil
    end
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
                worsened = v.worsened_already,
                dormant = v.dormant,
                wakes = v.wakesAt and math.Round(v.wakesAt - CurTime()),
                diagnosed = v.diagnosed,
                level = v.level and math.Round(v.level, 2)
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
                dormant = v.dormant,
                wakesAt = v.wakes and CurTime() + v.wakes,
                diagnosed = v.diagnosed,
                stopsIn = v.remaining and CurTime() + v.remaining,
                level = v.level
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

local bodyParts = {
    [HITGROUP_HEAD] = "kahsBodyHead",
    [HITGROUP_CHEST] = "kahsBodyChest",
    [HITGROUP_STOMACH] = "kahsBodyStomach",
    [HITGROUP_LEFTARM] = "kahsBodyArm",
    [HITGROUP_RIGHTARM] = "kahsBodyArm",
    [HITGROUP_LEFTLEG] = "kahsBodyLeg",
    [HITGROUP_RIGHTLEG] = "kahsBodyLeg"
}

-- the chat reason for a hit, the first matching damage type wins
local damageReasons = {
    {{DMG_BULLET, DMG_BUCKSHOT, DMG_SNIPER}, "kahsReasonShot", true},
    {{DMG_BLAST}, "kahsReasonExplosion"},
    {{DMG_SLASH}, "kahsReasonCut", true},
    {{DMG_CLUB, DMG_CRUSH}, "kahsReasonHit", true},
    {{DMG_FALL}, "kahsReasonFall"},
    {{DMG_BURN, DMG_SLOWBURN, DMG_PLASMA, DMG_ACID}, "kahsReasonBurned"},
    {{DMG_RADIATION}, "kahsReasonRadiation"},
    {{DMG_NERVEGAS, DMG_POISON}, "kahsReasonPoisoned"},
    {{DMG_PARALYZE}, "kahsReasonParalyzed"},
    {{DMG_DROWN}, "kahsReasonDrowning"}
}

local function getDamageReason(dmginfo, hitgroup)
    for _, v in ipairs(damageReasons) do
        for _, dmgType in ipairs(v[1]) do
            if dmginfo:IsDamageType(dmgType) then
                -- "you were shot in the leg" when we know where it hit
                if v[3] and bodyParts[hitgroup] then
                    return {v[2] .. "In", bodyParts[hitgroup]}
                end

                return {v[2]}
            end
        end
    end

    return {"kahsReasonHurt"}
end

hook.Add("PostEntityTakeDamage", "KAHS_PostEntityTakeDamage", function(ply, dmginfo, took)
    if !took or !ply:IsPlayer() or !ply:Alive() then return end
    if !ix.config.Get("AdvancedHealingSystemEnabled", true) or !ix.config.Get("AdvancedHealingSystemDamageStatuses", true) then return end

    -- damage from the statuses themselves shouldn't make new statuses
    if ply.kahsStatusDamage then return end

    -- only trust the hitgroup if it came from this same hit
    local hitgroup = ply.kahsHitGroupTime == CurTime() and ply.kahsHitGroup or HITGROUP_GENERIC
    local head = hitgroup == HITGROUP_HEAD
    local leg = hitgroup == HITGROUP_LEFTLEG or hitgroup == HITGROUP_RIGHTLEG
    local arm = hitgroup == HITGROUP_LEFTARM or hitgroup == HITGROUP_RIGHTARM
    local limb = leg or arm

    -- every new status from this hit gets this reason in chat
    ply.kahsReason = getDamageReason(dmginfo, hitgroup)

    local damage = dmginfo:GetDamage()
    -- the chances below are for hits of 25 damage or more, weaker hits scale them down
    local severity = math.Clamp(damage / 25, 0, 1) * ix.config.Get("AdvancedHealingSystemDamageStatusChance", 1)

    local function tryGive(statusName, percent, time)
        if math.Rand(0, 100) < percent * severity then
            ply:GiveHealthStatus(statusName, time)
        end
    end

    local function isType(...)
        for _, dmgType in ipairs({...}) do
            if dmginfo:IsDamageType(dmgType) then return true end
        end

        return false
    end

    if damage >= 10 then
        tryGive("shock", 35)
    end

    tryGive("pain", 80)

    -- fall
    if isType(DMG_FALL) then
        tryGive("bruises", 50)
        tryGive("lacerations", 10)

        if damage > 20 then
            tryGive("broken_leg", 30)
        end
    end

    -- slash
    if isType(DMG_SLASH) then
        tryGive("slash_wounds", 60)
        tryGive("bruises", 10)
        tryGive("lacerations", 20)

        if head then
            tryGive("concussion", 10)
        end
    end

    -- blunt damage
    if isType(DMG_CLUB, DMG_BLAST, DMG_CRUSH) then
        tryGive("bruises", 60)
        tryGive("lacerations", 10)

        if !limb then
            tryGive("organ_damage", 8)
            tryGive("internal_wounds", 15)
        end

        if head then
            tryGive("concussion", 35)
        elseif isType(DMG_BLAST) then
            tryGive("concussion", 20)
        end

        if leg then
            tryGive("broken_leg", 12)
        elseif arm then
            tryGive("broken_arm", 12)
        end
    end

    -- gun damage
    if isType(DMG_BULLET, DMG_BUCKSHOT, DMG_SNIPER) then
        tryGive("gunshot_wounds", 75)
        tryGive("retained_bullet", 15)
        tryGive("lacerations", 15)

        -- limb shots don't reach the organs
        if !limb then
            tryGive("organ_damage", 15)
            tryGive("internal_wounds", 20)
        end

        if head then
            tryGive("concussion", 25)
        elseif leg then
            tryGive("broken_leg", 15)
        elseif arm then
            tryGive("broken_arm", 15)
        end
    end

    -- burn damage
    if isType(DMG_ACID, DMG_SLOWBURN, DMG_PLASMA, DMG_BURN) then
        tryGive("burn", 50, math.random(100, 300))
    end

    -- radiation
    if isType(DMG_RADIATION) then
        tryGive("radiation", 50, math.random(50, 200))
    end

    -- nervegas / paralysis
    if isType(DMG_NERVEGAS, DMG_POISON) then
        tryGive("nerve_damage", 60, math.random(10, 30))
    end

    -- these two are what the damage is, not a side effect of it
    if isType(DMG_PARALYZE) then
        ply:GiveHealthStatus("paralysis", math.random(10, 30))
    end

    if isType(DMG_DROWN) then
        ply:GiveHealthStatus("oxygen_low", 10)
    end

    ply.kahsReason = nil
end)

-- loud enough that people nearby hear it, so hiding while sick is harder
function KAHS_Cough(ply)
    ply:EmitSound(ply:GetCoughSound(), 70, math.random(95, 105))
    ply:ViewPunch(Angle(math.Rand(2, 4), math.Rand(-1, 1), 0))

    KAHS_CoughVirus(ply)
end

local next_health_check = 0
hook.Add("Tick", "KAHS_Tick", function()
    if next_health_check > CurTime() then return end
    next_health_check = CurTime() + 0.1

    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

    -- with the downed system on they only go down from it
    local lethal = ix.config.Get("AdvancedHealingSystemLethal", false) or KAHS_IsDownedEnabled()
    local damageSpeed = ix.config.Get("AdvancedHealingSystemDamageSpeed", 0.3)
    -- extra seconds taken off each check while sleeping
    local sleepBonus = 0.1 * (ix.config.Get("AdvancedHealingSystemSleepHealRate", 4) - 1)
    -- the same for being around people
    local companyBonus = 0.1 * (ix.config.Get("AdvancedHealingSystemCompanyHealRate", 3) - 1)

    for _, v in ipairs(player.GetAll()) do
        if !v:Alive() then continue end

        v:KAHS_CheckTwoHanded()

        local statuses = v:GetHealthStatus()
        local sleeping = isSleeping(v)
        local comforted = false

        -- backwards so removing doesn't skip anything
        for i = #statuses, 1, -1 do
            local hStatus = statuses[i]
            local stat = SH_KAHS_HEALTH_STATUSES[hStatus.name]

            if sleeping and !stat.no_timer and !stat.progressive and ((stat.reduced_by and table.HasValue(stat.reduced_by, "sleeping")) or (stat.healed_by and table.HasValue(stat.healed_by, "sleeping"))) then
                if hStatus.stopsIn then
                    hStatus.stopsIn = hStatus.stopsIn - sleepBonus
                else
                    hStatus.stopsIn = CurTime() + KAHS_HealTime(stat, v)
                end
            end

            if hStatus.stopsIn and stat.reduced_by and table.HasValue(stat.reduced_by, "company") and hasCompany(v) then
                hStatus.stopsIn = hStatus.stopsIn - companyBonus
                comforted = true
            end

            -- also clears statuses that got turned off in the config while someone had them
            if (hStatus.stopsIn and hStatus.stopsIn < CurTime()) or !KAHS_IsStatusAllowed(hStatus.name) then
                table.remove(statuses, i)
                v:KAHS_QueueUpdate()

                if hStatus.name == "virus" then
                    v:KAHS_RecoverFromVirus()
                end

                -- wore off on its own, not turned off in the config
                if stat.leaves and hStatus.stopsIn and hStatus.stopsIn < CurTime() then
                    v:GiveHealthStatus(stat.leaves, nil, nil, nil, {"kahsReasonWoreOff", hStatus.name})
                    hook.Run("HealthStatusWoreOff", v, hStatus.name, stat.leaves)
                end

                continue
            end

            -- the virus wakes up on its own, see sv_virus.lua
            if hStatus.dormant and stat.onset and hStatus.wakesAt and hStatus.wakesAt < CurTime() then
                hStatus.dormant = nil
                hStatus.wakesAt = nil

                v:KAHS_AddReason({"kahsReasonFeelWorse"}, hStatus.name)
                v:KAHS_QueueUpdate()
            end

            -- no symptoms yet
            if hStatus.dormant then continue end

            -- an untreated bleeding wound makes you lose blood (~30s on average)
            if hStatus.bleeding and math.random(1, 300) == 1 and !v:GetHealthStatusByName("bloodloss") then
                v:GiveHealthStatus("bloodloss", nil, nil, nil, {"kahsReasonBleeding", hStatus.name})
            end

            -- untreated wounds can get infected (~10min on average)
            if stat.can_get_infected and !hStatus.infected and KAHS_IsStatusAllowed("infection")
            and math.Rand(0, 6000) < KAHS_GetTraitMultiplier(v, "infection") then
                hStatus.infected = true
                v:GiveHealthStatus("infection", nil, nil, nil, {"kahsReasonInfected", hStatus.name})
            end

            if stat.causes then
                for causedName, chance in pairs(stat.causes) do
                    if math.random(1, chance) == 1 and !v:GetHealthStatusByName(causedName) then
                        v:GiveHealthStatus(causedName, nil, nil, nil, {"kahsReasonCausedBy", hStatus.name})
                    end
                end
            end

            if stat.coughs and !v.kahsDowned then
                -- the first one comes a bit after getting it, not instantly
                if !hStatus.nextCough then
                    hStatus.nextCough = CurTime() + math.Rand(5, 15)
                elseif hStatus.nextCough < CurTime() then
                    hStatus.nextCough = CurTime() + math.Rand(15, 40)
                    KAHS_Cough(v)
                end
            end

            if stat.health_drop_by and hStatus.nextDecay < CurTime() then
                hStatus.nextDecay = CurTime() + (stat.health_drop_delay / damageSpeed)

                local health = v:Health() - stat.health_drop_by
                local canKill = lethal and stat.can_kill and !v.kahsDowned and !v:KAHS_CantGoDown()

                --print(health, lethal, stat.can_kill, v.kahsDowned)

                if canKill and health < 1 then
                    local dmg = DamageInfo()
                    dmg:SetDamage(v:Health())
                    dmg:SetAttacker(v)
                    dmg:SetInflictor(v)
                    dmg:SetDamageType(stat.dmg_type or DMG_GENERIC)

                    v.kahsStatusDamage = true
                    v:TakeDamageInfo(dmg)
                    v.kahsStatusDamage = nil

                    break
                elseif canKill then
                    v:SetHealth(health)
                else
                    -- not lethal, stop draining at 6 hp
                    v:SetHealth(math.max(health, math.min(v:Health(), 6)))
                end
            end
        end

        -- the timers move faster while sleeping or around people, keep the client's countdown in step
        if (sleeping or comforted) and (v.kahsNextSleepSync or 0) < CurTime() then
            v.kahsNextSleepSync = CurTime() + 2
            v:KAHS_QueueUpdate()
        end
    end
end)
