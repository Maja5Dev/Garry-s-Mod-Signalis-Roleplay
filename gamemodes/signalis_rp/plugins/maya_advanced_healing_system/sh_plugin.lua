
-- every icon in materials/kahs, the client tints them
KAHS_ICONS = {
    "injury", "bleeding", "infected", "mood", "other",
    "bone", "bullet", "flame", "radiation", "lungs", "bolt", "pain",
    "syringe", "slash", "heart", "concussion", "eye", "bruise", "warning", "rhythm"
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
    include("sv_downed.lua")
    include("sv_arms.lua")
    include("sv_virus.lua")
else
    include("cl_plugin.lua")
end

PLUGIN.name = "Advanced healing system"
PLUGIN.author = "Maya"
PLUGIN.description = "Makes the healing system more advanced."
PLUGIN.license = [[meow]]

-- not everyone has the real heartbeat, the other one comes with Half-Life 2
-- returns the path and what to multiply the pitch with
function KAHS_GetHeartbeatSound()
    if file.Exists("sound/lowhp/hbeat.wav", "GAME") then
        return "lowhp/hbeat.wav", 1
    end

    return "physics/body/body_medium_impact_soft1.wav", 0.6
end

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
ix.config.Add("AdvancedHealingSystemDamageSpeed", 0.3, "Speed of damage getting to the player from health statuses", nil, {
    data = {min = 0.1, max = 3, decimals = 1},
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
ix.config.Add("AdvancedHealingSystemCompanyHealRate", 3, "How many times faster depression and sadness fade while around other people", nil, {
    data = {min = 1, max = 10, decimals = 1},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemOnsetTime", 1, "Multiplier for how long poisons and drugs take until the first symptoms, 0 makes them work instantly", nil, {
    category = "Advanced Healing System",
    data = {min = 0, max = 5, decimals = 1}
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
ix.config.Add("AdvancedHealingSystemDamageStatusChance", 1, "Multiplier for how likely getting hurt gives health statuses, weak hits are always less likely to", nil, {
    data = {min = 0, max = 5, decimals = 2},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemSideEffects", true, "Whether medicine can give side effects like opiate addiction", nil, {
    category = "Advanced Healing System"
})

ix.config.Add("AdvancedHealingSystemBrokenArmLoseWeapon", 80, "Percent chance to lose the weapon in your hands when your arm breaks, it falls down or goes into the inventory", nil, {
    data = {min = 0, max = 100},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemBrokenArmDropWeapon", 60, "Percent chance that a weapon lost to a broken arm falls down instead of going into the inventory", nil, {
    data = {min = 0, max = 100},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemBrokenArmNoRifles", true, "Whether a broken arm prevents using rifles and other two-handed weapons", nil, {
    category = "Advanced Healing System"
})

ix.config.Add("AdvancedHealingSystemKnockDamage", 20, "Lowest damage of a single hit that can knock the weapon out of someone's hands, after armor. Bullets need twice as much", nil, {
    data = {min = 1, max = 200},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemKnockChance", 25, "Percent chance for a hit with exactly that damage to knock the weapon out, harder hits are more likely to. 0 turns it off", nil, {
    data = {min = 0, max = 100},
    category = "Advanced Healing System"
})

ix.config.Add("AdvancedHealingSystemOverdoseTime", 20, "Seconds someone is unconscious after taking another stimulant while the last one still works, 0 turns it off", nil, {
    data = {min = 0, max = 120},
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

ix.config.Add("AdvancedHealingSystemDowned", false, "Whether people get downed instead of dying, they stay where they fell until someone treats them", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDownedChoice", true, "Whether people get asked if they want to stay downed, die or ignore it, off means they always get downed", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDownedIgnoreTime", 180, "Seconds someone can't die or get downed after choosing to ignore it, 0 takes that choice away (needs DownedChoice)", nil, {
    data = {min = 0, max = 1800},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDownedPK", true, "Whether people can choose to die for good when downed, it locks their character until staff use /CharUnban (needs DownedChoice)", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDownedTime", 300, "Seconds until someone downed gets back up on their own (or dies, see DownedDeath), 0 means they stay down until someone helps", nil, {
    data = {min = 0, max = 3600},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDownedDeath", false, "Whether someone downed dies when their time runs out instead of getting back up", nil, {
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemDownedFinish", false, "Whether hurting someone who's already downed kills them", nil, {
    category = "Advanced Healing System"
})

ix.config.Add("AdvancedHealingSystemVirusChance", 2, "Percent chance per hour for each player to catch a virus out of nowhere, 0 turns it off", nil, {
    data = {min = 0, max = 100, decimals = 1},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemVirusSpread", 1, "Multiplier for how easily the virus spreads between people, 0 stops it from spreading", nil, {
    data = {min = 0, max = 5, decimals = 1},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemVirusIncubation", 5, "Minutes between catching the virus and the first symptoms, they can already spread it", nil, {
    data = {min = 0, max = 60},
    category = "Advanced Healing System"
})
ix.config.Add("AdvancedHealingSystemVirusImmunity", 60, "Minutes someone can't catch the virus again after recovering from it", nil, {
    data = {min = 0, max = 1440},
    category = "Advanced Healing System"
})

-- answers to being downed
KAHS_DOWNED_STAY = 0
KAHS_DOWNED_DIE = 1
KAHS_DOWNED_IGNORE = 2
KAHS_DOWNED_PK = 3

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
    local status = SH_KAHS_HEALTH_STATUSES[statusName]

    -- belongs to another system that's turned off
    if status and status.needs_config and !ix.config.Get(status.needs_config, false) then return false end

    return key != nil and ix.config.Get(key, true)
end

-- from the traits plugin, 1 when it's not there
function KAHS_GetTraitMultiplier(client, name)
    return client.GetTraitMultiplier and client:GetTraitMultiplier(name) or 1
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

-- only for people who can use the commands, so nobody else can look up the hidden statuses
local function SuggestStatuses(command, client)
    local result = {}

    if !client:IsStaff() and !ix.config.Get("AdvancedHealingSystemPlayersControl", false) then
        return result
    end

    for statusName, status in pairs(SH_KAHS_HEALTH_STATUSES) do
        if KAHS_IsStatusAllowed(statusName) then
            result[#result + 1] = {text = status.name, value = statusName, description = statusName}
        end
    end

    return result
end

ix.command.Add("GiveHealthStatus", {
    description = "@cmdGiveHealthStatus",
    superAdminOnly = false,
    arguments = {
        ix.type.string,
        ix.type.number,
        ix.type.bool,
        ix.type.bool
    },
    suggestions = {SuggestStatuses},
    OnRun = function(self, client, status, time, bleeding, infected)
        if !SH_KAHS_HEALTH_STATUSES[status] then
            return "@kahsStatusNotFound", status
        end

        if !KAHS_IsStatusAllowed(status) then
            return "@kahsStatusDisabled", SH_KAHS_HEALTH_STATUSES[status].name
        end

        if ix.config.Get("AdvancedHealingSystemEnabled", true) and (client:IsStaff() or ix.config.Get("AdvancedHealingSystemPlayersControl", false)) then
            if client:KAHS_IsImmune() then
                return "@kahsIsImmune", client:Nick()
            end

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
    suggestions = {SuggestStatuses},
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

ix.command.Add("CharRevive", {
    description = "@cmdCharRevive",
    adminOnly = true,
    arguments = ix.type.character,
    OnRun = function(self, client, target)
        local ply = target:GetPlayer()

        if !IsValid(ply) or !ply.kahsDowned then
            return "@kahsNotDowned"
        end

        ply:KAHS_Revive()
        ix.log.Add(client, "kahs", client:Nick() .. " revived " .. ply:Nick())

        return "@kahsRevived", ply:Nick()
    end
})

ix.command.Add("CharHealthImmunity", {
    description = "@cmdCharHealthImmunity",
    adminOnly = true,
    arguments = {
        ix.type.character,
        ix.type.number,
        ix.type.bool
    },
    OnRun = function(self, client, target, minutes, clarstatuses)
        local ply = target:GetPlayer()

        if !IsValid(ply) then
            return "@plyNoExist"
        end

        minutes = math.max(minutes, 0)
        ply:KAHS_SetImmunity(minutes * 60, clarstatuses)

        if minutes == 0 then
            ix.log.Add(client, "kahs", client:Nick() .. " removed the health immunity of " .. ply:Nick())
            return "@kahsImmunityRemoved", ply:Nick()
        end

        ix.log.Add(client, "kahs", client:Nick() .. " made " .. ply:Nick() .. " immune to health statuses for " .. minutes .. " minutes")

        if ply != client then
            ply:NotifyLocalized("kahsImmunityReceived", minutes)
        end

        return "@kahsImmunityGiven", ply:Nick(), minutes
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

-- rifles, shotguns, submachine guns and everything else that goes in the primary slot,
-- items can choose with ITEM.twoHanded
function KAHS_IsTwoHandedItem(item)
    if !item.isWeapon then return false end
    if item.twoHanded != nil then return item.twoHanded end

    return item.weaponCategory == "primary"
end

local twoHandedClasses

-- by class, the client doesn't know which item a weapon came from
function KAHS_IsTwoHanded(weapon)
    if !twoHandedClasses then
        twoHandedClasses = {}

        for _, item in pairs(ix.item.list) do
            if item.class and KAHS_IsTwoHandedItem(item) then
                twoHandedClasses[item.class] = true
            end
        end
    end

    return twoHandedClasses[weapon:GetClass()] == true
end

function KAHS_HasWeakArm(ply)
    return ply:GetNetVar("kahsNoTwoHanded", false) and ix.config.Get("AdvancedHealingSystemBrokenArmNoRifles", true)
end

function KAHS_CantHold(ply, weapon)
    return IsValid(weapon) and KAHS_HasWeakArm(ply) and KAHS_IsTwoHanded(weapon)
end

-- the server has its own in sv_arms.lua, this is so it doesn't switch for a moment
if CLIENT then
    hook.Add("PlayerSwitchWeapon", "KAHS_PlayerSwitchWeapon", function(ply, oldWeapon, newWeapon)
        if KAHS_CantHold(ply, newWeapon) then return true end
    end)
end

-- slows the player down or speeds them up from their statuses, done here instead of SetRunSpeed
-- so class speed, stamina and the speed configs don't overwrite it
hook.Add("SetupMove", "KAHS_SetupMove", function(ply, mv, cmd)
    if ply:GetMoveType() == MOVETYPE_NOCLIP then return end

    local mul = ply:GetNetVar("kahsSpeed", 1)
    local maxSpeed = mv:GetMaxClientSpeed()

    -- can't sprint, cap at walking speed
    if ply:GetNetVar("kahsNoSprint") then
        maxSpeed = math.min(maxSpeed, ply:GetWalkSpeed())
    end

    if mul != 1 or maxSpeed != mv:GetMaxClientSpeed() then
        mv:SetMaxClientSpeed(maxSpeed * mul)
        mv:SetMaxSpeed(math.min(mv:GetMaxSpeed() * math.max(mul, 1), maxSpeed * mul))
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

    -- until it's put away
    if KAHS_CantHold(ply, ply:GetActiveWeapon()) then
        cmd:RemoveKey(IN_ATTACK)
        cmd:RemoveKey(IN_ATTACK2)
    end
end)

-- hurt players tire out faster and catch their breath slower, stimulants do the opposite
-- traits are in here too, only the first hook that returns something counts
hook.Add("AdjustStaminaOffset", "KAHS_AdjustStaminaOffset", function(client, offset)
    local mul = client:GetNetVar("kahsStamina", 1) * KAHS_GetTraitMultiplier(client, "stamina")

    if mul != 1 then
        return offset > 0 and offset * mul or offset / mul
    end
end)
