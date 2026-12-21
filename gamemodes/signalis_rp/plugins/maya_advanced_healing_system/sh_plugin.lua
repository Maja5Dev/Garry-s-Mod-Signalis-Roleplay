
-- every icon in materials/kahs, the client tints them
KAHS_ICONS = {
    "injury", "bleeding", "infected", "mood", "other",
    "bone", "bullet", "flame", "radiation", "lungs", "bolt", "pain",
    "syringe", "slash", "heart", "concussion", "eye", "bruise", "warning"
}

if SERVER then
    for _, name in ipairs(KAHS_ICONS) do
        resource.AddSingleFile("materials/kahs/" .. name .. ".png")
    end

    AddCSLuaFile("cl_health_view.lua")
    AddCSLuaFile("cl_effects.lua")
    AddCSLuaFile("cl_help.lua")
    AddCSLuaFile("sh_config.lua")
    AddCSLuaFile("cl_plugin.lua")
    include("sh_config.lua")
    include("sv_plugin.lua")
else
    include("cl_plugin.lua")
end

PLUGIN.name = "Advanced healing system"
PLUGIN.author = "Maya"
PLUGIN.description = "Makes the healing system more advanced."
PLUGIN.license = [[meow]]

-- shared so the client sees the real values too
ix.config.Add("AdvancedHealingSystemEnabled", true, "Whether or to enable the advanced healing system.", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemLethal", false, "Whether health statuses are lethal", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemPlayersControl", false, "Whether players can change their own statuses", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDamageSpeed", 1, "Speed of damage getting to the player from health statuses", nil, {
    data = {min = 0.2, max = 3, decimals = 1},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemMinSpeed", 0.3, "Lowest movement speed and stamina multiplier health statuses can stack down to", nil, {
    data = {min = 0.1, max = 1, decimals = 2},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemTreatmentTime", 1, "Multiplier for how long using medicine on someone takes, 0 makes it instant", nil, {
    data = {min = 0, max = 3, decimals = 1},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemSleepHealRate", 4, "How many times faster statuses heal while sleeping (lying down with /CharFallOver)", nil, {
    data = {min = 1, max = 10, decimals = 1},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemHealTime", 1, "Multiplier for how long statuses take to heal on their own", nil, {
    data = {min = 0.1, max = 5, decimals = 1},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemMaxTreatments", 0, "How many statuses one use of a medicine can heal or ease, 0 means all of them (medicaments with max_treats ignore this)", nil, {
    data = {min = 0, max = 10},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDamageStatuses", true, "Whether getting hurt gives health statuses", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemSideEffects", true, "Whether medicine can give side effects like opiate addiction", nil, {
    category = "Advanced Healing System"
})

ix.config.Add("AdvancedHealingSystemHiddenStatuses", true, "Whether people only see vague symptoms of statuses they don't know until they get diagnosed", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDiagnoseKnowledge", 1, "Lowest Medical Knowledge needed to diagnose someone", nil, {
    data = {min = 0, max = 6},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDiagnoseNeedsTool", true, "Whether diagnosing needs a diagnostic tool in your inventory", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDiagnoseTime", 5, "Seconds it takes to diagnose someone, 0 makes it instant", nil, {
    data = {min = 0, max = 30},
    category = "Advanced Healing System"
})

-- one on/off switch per status, "gunshot_wounds" becomes "AllowGunshotWounds"
KAHS_STATUS_CONFIGS = {}

for statusName, status in pairs(SH_KAHS_HEALTH_STATUSES) do
    local key = "Allow" .. statusName:gsub("^%l", string.upper):gsub("_(%l)", string.upper)

    KAHS_STATUS_CONFIGS[statusName] = key
    ix.config.Add(key, true, "Whether players can get " .. status.name, nil, {
        category = "Advanced Healing System Statuses"
    })
end

function KAHS_IsStatusAllowed(statusName)
    local key = KAHS_STATUS_CONFIGS[statusName]

    return key != nil and ix.config.Get(key, true)
end

function KAHS_GetMedicalKnowledge(client)
    local character = client:GetCharacter()

    return character and character:GetAttribute("medical", 0) or 0
end

-- whether this character knows what the status is, from experience or training
function KAHS_KnowsStatus(client, statusName)
    local status = SH_KAHS_HEALTH_STATUSES[statusName]
    if !status or status.known or !ix.config.Get("AdvancedHealingSystemHiddenStatuses", true) then return true end

    local character = client:GetCharacter()
    if !character then return false end

    -- learned by being diagnosed with it before
    if character:GetData("kahsKnown", {})[statusName] then return true end

    return KAHS_GetMedicalKnowledge(client) >= (status.diagnose_level or 1)
end

-- the best diagnostic tool they carry, nil if they have none
function KAHS_GetDiagnosticBonus(client)
    local character = client:GetCharacter()
    if !character then return end

    local best

    for _, item in pairs(character:GetInventory():GetItems()) do
        local bonus = SH_KAHS_DIAGNOSTIC_TOOLS[item.uniqueID]

        if bonus and (!best or bonus > best) then
            best = bonus
        end
    end

    if !best and !ix.config.Get("AdvancedHealingSystemDiagnoseNeedsTool", true) then
        return 0
    end

    return best
end

function KAHS_CanDiagnose(client)
    return KAHS_GetMedicalKnowledge(client) >= ix.config.Get("AdvancedHealingSystemDiagnoseKnowledge", 1)
end

-- what someone sees for a status they have (or are looking at), the symptom if they don't know it
function KAHS_GetStatusDisplay(hStatus)
    local status = SH_KAHS_HEALTH_STATUSES[hStatus.name]

    if hStatus.identified == false then
        return status.symptom or "kahsUnknownSymptom", status.symptom_description
    end

    return status.name, status.description
end

ix.option.Add("kahsScreenEffects", ix.type.bool, true, {
    category = "Visual Effects"
})

ix.option.Add("kahsStatusMessages", ix.type.bool, true, {
    category = "chat"
})

ix.command.Add("GiveHealthStatus", {
    description = "@cmdGiveHealthStatus",
    superAdminOnly = false,
    arguments = {
        ix.type.string,
        ix.type.number,
        ix.type.bool,
        ix.type.bool
    },
    OnRun = function(self, client, status, time, bleeding, infected)
        if !SH_KAHS_HEALTH_STATUSES[status] then
            return "@kahsStatusNotFound", status
        end

        if !KAHS_IsStatusAllowed(status) then
            return "@kahsStatusDisabled", SH_KAHS_HEALTH_STATUSES[status].name
        end

        if ix.config.Get("AdvancedHealingSystemEnabled", true) and (client:IsStaff() or ix.config.Get("AdvancedHealingSystemPlayersControl", false)) then
            client:GiveHealthStatus(status, time, bleeding or false, infected or false)
        else
            client:NotifyLocalized("cmdHealthStatusError")
        end
    end
})

ix.command.Add("RemoveHealthStatus", {
    description = "@cmdRemoveHealthStatus",
    superAdminOnly = false,
    arguments = {
        ix.type.string
    },
    OnRun = function(self, client, status)
        if ix.config.Get("AdvancedHealingSystemEnabled", true) and (client:IsStaff() or ix.config.Get("AdvancedHealingSystemPlayersControl", false)) then
            client:RemoveHealthStatus(status)
        else
            client:NotifyLocalized("cmdHealthStatusError")
        end
    end
})

ix.command.Add("RemoveAllHealthStatuses", {
    description = "@cmdRemoveAllHealthStatuses",
    superAdminOnly = false,
    OnRun = function(self, client)
        if ix.config.Get("AdvancedHealingSystemEnabled", true) and (client:IsStaff() or ix.config.Get("AdvancedHealingSystemPlayersControl", false)) then
            client:RemoveAllHealthStatuses()
        else
            client:NotifyLocalized("cmdHealthStatusError")
        end
    end
})

ix.command.Add("Health", {
    description = "@cmdHealth",
    superAdminOnly = false,
    OnRun = function(self, client)
        net.Start("kahs_viewHealthMenu")
            net.WriteTable(KAHS_GetStatusesFor(client, client))
            net.WriteEntity(client)
        net.Send(client)
    end
})

-- slows the player down from their statuses, done here instead of SetRunSpeed
-- so class speed, stamina and the speed configs don't overwrite it
hook.Add("SetupMove", "KAHS_SetupMove", function(ply, mv, cmd)
    if ply:GetMoveType() == MOVETYPE_NOCLIP then return end

    local mul = ply:GetNetVar("kahsSpeed", 1)
    local maxSpeed = mv:GetMaxClientSpeed()

    -- can't sprint, cap at walking speed
    if ply:GetNetVar("kahsNoSprint") then
        maxSpeed = math.min(maxSpeed, ply:GetWalkSpeed())
    end

    if mul < 1 or maxSpeed != mv:GetMaxClientSpeed() then
        mv:SetMaxClientSpeed(maxSpeed * mul)
        mv:SetMaxSpeed(math.min(mv:GetMaxSpeed(), maxSpeed * mul))
    end
end)

-- dropping the keys here so stamina doesn't drain from holding shift either
hook.Add("StartCommand", "KAHS_StartCommand", function(ply, cmd)
    if ply:GetMoveType() == MOVETYPE_NOCLIP then return end

    if ply:GetNetVar("kahsNoSprint") then
        cmd:RemoveKey(IN_SPEED)
    end

    if ply:GetNetVar("kahsNoJump") then
        cmd:RemoveKey(IN_JUMP)
    end
end)

-- hurt players tire out faster and catch their breath slower, stimulants do the opposite
hook.Add("AdjustStaminaOffset", "KAHS_AdjustStaminaOffset", function(client, offset)
    local mul = client:GetNetVar("kahsStamina", 1)

    if mul != 1 then
        return offset > 0 and offset * mul or offset / mul
    end
end)
