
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
    AddCSLuaFile("sh_config.lua")
    AddCSLuaFile("cl_plugin.lua")
    include("sh_config.lua")
    include("sv_plugin.lua")
else
    include("cl_plugin.lua")
end

PLUGIN.name = "Advanced healing system"
PLUGIN.author = "Maya (Kanade)"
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

ix.option.Add("kahsScreenEffects", ix.type.bool, true, {
    category = "Visual Effects"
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
            net.WriteTable(client:GetHealthStatus())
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

-- hurt players tire out faster and catch their breath slower
hook.Add("AdjustStaminaOffset", "KAHS_AdjustStaminaOffset", function(client, offset)
    local mul = client:GetNetVar("kahsStamina", 1)

    if mul < 1 then
        return offset > 0 and offset * mul or offset / mul
    end
end)
