
-- screen effects from the "effects" field of the statuses, see sh_config.lua

local vignette = ix.util.GetMaterial("helix/gui/vignette.png")

-- what's being drawn right now, eases toward the target so effects fade in and out
local current = {desaturate = 0, vignette = 0, pulse = 0, blur = 0, sway = 0, aim_sway = 0, tint_amount = 0}
local tintColor = Color(255, 255, 255)

local colorModify = {
    ["$pp_colour_addr"] = 0,
    ["$pp_colour_addg"] = 0,
    ["$pp_colour_addb"] = 0,
    ["$pp_colour_brightness"] = 0,
    ["$pp_colour_contrast"] = 1,
    ["$pp_colour_colour"] = 1,
    ["$pp_colour_mulr"] = 0,
    ["$pp_colour_mulg"] = 0,
    ["$pp_colour_mulb"] = 0
}

local function effectsEnabled()
    local client = LocalPlayer()

    -- Think runs before we've fully joined
    return IsValid(client) and ix.config.Get("AdvancedHealingSystemEnabled", true) and ix.option.Get("kahsScreenEffects", true)
        and client:Alive() and client:GetCharacter() != nil
end

-- strongest value of every effect over the statuses we have
local function getTargets()
    local targets = {desaturate = 0, vignette = 0, pulse = 0, blur = 0, sway = 0, aim_sway = 0, tint_amount = 0}

    if !effectsEnabled() then return targets end

    for _, v in pairs(LocalHealthStatuses) do
        local status = SH_KAHS_HEALTH_STATUSES[v.name]

        if status and !v.dormant and (!v.stopsIn or v.stopsIn > CurTime()) then
            -- progressive ones get stronger with their level
            local strength = status.progressive and (v.level or 0) / 100 or 1

            if status.aim_sway then
                targets.aim_sway = math.max(targets.aim_sway, status.aim_sway * strength)
            end

            if status.effects then
                for k, value in pairs(status.effects) do
                    if isnumber(value) and targets[k] then
                        targets[k] = math.max(targets[k], value * strength)
                    end
                end

                if status.effects.tint and (status.effects.tint_amount or 0) * strength >= targets.tint_amount then
                    tintColor = status.effects.tint
                end
            end
        end
    end

    return targets
end

hook.Add("Think", "KAHS_EffectsThink", function()
    local targets = getTargets()
    local speed = FrameTime() * 0.5

    for k, value in pairs(targets) do
        current[k] = math.Approach(current[k], value, speed * math.max(1, math.abs(value - current[k]) * 2))
    end
end)

hook.Add("RenderScreenspaceEffects", "KAHS_RenderScreenspaceEffects", function()
    if current.desaturate > 0 or current.tint_amount > 0 then
        colorModify["$pp_colour_colour"] = 1 - current.desaturate
        colorModify["$pp_colour_addr"] = tintColor.r / 255 * current.tint_amount * 0.25
        colorModify["$pp_colour_addg"] = tintColor.g / 255 * current.tint_amount * 0.25
        colorModify["$pp_colour_addb"] = tintColor.b / 255 * current.tint_amount * 0.25
        DrawColorModify(colorModify)
    end

    if current.blur > 0.01 then
        DrawMotionBlur(math.Clamp(1 - current.blur * 0.85, 0.1, 1), current.blur, 0.01)
    end
end)

hook.Add("HUDPaintBackground", "KAHS_HUDPaintBackground", function()
    local w, h = ScrW(), ScrH()

    if current.vignette > 0.01 then
        surface.SetMaterial(vignette)
        surface.SetDrawColor(0, 0, 0, 255 * current.vignette)
        surface.DrawTexturedRect(0, 0, w, h)
    end

    if current.pulse > 0.01 then
        -- two quick beats then a pause
        local beat = (CurTime() * 1.2) % 1
        local strength = math.max(0, 1 - beat * 6) + math.max(0, 1 - math.abs(beat - 0.25) * 6) * 0.6

        surface.SetMaterial(vignette)
        surface.SetDrawColor(170, 20, 25, 200 * current.pulse * strength)
        surface.DrawTexturedRect(0, 0, w, h)
    end
end)

-- slow wandering offset, only the change since last frame gets applied so it never adds up
local lastSway = Angle(0, 0, 0)

local function swayOffset(amount)
    local t = CurTime()

    return Angle(
        (math.sin(t * 0.9) + math.sin(t * 2.3) * 0.4) * amount * 0.6,
        (math.sin(t * 0.7 + 1.3) + math.sin(t * 1.9) * 0.5) * amount,
        0
    )
end

local raised = 0

hook.Add("CreateMove", "KAHS_CreateMove", function(cmd)
    local client = LocalPlayer()

    -- aim sway only matters while you're actually aiming, eased so raising doesn't snap the view
    raised = math.Approach(raised, client:IsWepRaised() and 1 or 0, FrameTime() * 2)
    local amount = current.sway + current.aim_sway * 1.5 * raised

    local sway = swayOffset(amount)

    if amount > 0.01 or lastSway != angle_zero then
        local angles = cmd:GetViewAngles() + (sway - lastSway)
        angles.p = math.Clamp(angles.p, -89, 89)

        cmd:SetViewAngles(angles)
    end

    lastSway = amount > 0.01 and sway or angle_zero
end)
