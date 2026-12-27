
-- screen effects from the "effects" field of the statuses, see sh_config.lua

local vignette = ix.util.GetMaterial("helix/gui/vignette.png")

-- what's being drawn right now, eases toward the target so effects fade in and out
local current = {
    desaturate = 0, vignette = 0, pulse = 0, blur = 0, sway = 0, aim_sway = 0, tint_amount = 0,
    frost = 0, shiver = 0, glow_amount = 0, breathe = 0, drowsy = 0, warp = 0, specks_amount = 0
}

-- colours of the effects above, the strongest status decides
local colors = {
    tint = Color(255, 255, 255),
    glow = Color(255, 255, 255),
    specks = Color(255, 255, 255)
}

-- for effects that get drawn somewhere else, like the frost in maya_cold_status.lua
function KAHS_GetScreenEffect(name)
    return current[name] or 0
end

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

local targets = {}

-- strongest value of every effect over the statuses we have
local function getTargets()
    for k in pairs(current) do
        targets[k] = 0
    end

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

                for k in pairs(colors) do
                    local amount = k .. "_amount"

                    if status.effects[k] and (status.effects[amount] or 0) * strength >= targets[amount] then
                        colors[k] = status.effects[k]
                    end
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
    local tintColor = colors.tint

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

    if current.warp > 0.01 then
        -- comes and goes, but never stops completely
        DrawMaterialOverlay("effects/water_warp01", current.warp * 0.03 * (0.65 + math.sin(CurTime() * 0.6) * 0.35))
    end
end)

local MAX_SPECKS = 30
local specks = {}

-- small squares that fade in and out all over the screen
local function drawSpecks(w, h)
    local time = CurTime()
    local color = colors.specks
    local alpha = 170 * math.min(current.specks_amount * 2, 1)

    for i = 1, math.ceil(MAX_SPECKS * math.min(current.specks_amount, 1)) do
        local speck = specks[i]

        if !speck or time > speck.start + speck.length then
            speck = speck or {}
            speck.x, speck.y = math.random(), math.random()
            speck.size = math.random(1, 3) * math.max(h / 1080, 1)
            speck.start = time + math.Rand(0, 1)
            speck.length = math.Rand(0.3, 1.2)
            specks[i] = speck
        end

        local fraction = (time - speck.start) / speck.length

        if fraction > 0 then
            surface.SetDrawColor(color.r, color.g, color.b, alpha * math.sin(fraction * math.pi))
            surface.DrawRect(speck.x * w, speck.y * h, speck.size, speck.size)
        end
    end
end

local gradientUp = Material("vgui/gradient-u")
local gradientDown = Material("vgui/gradient-d")

local BLINK_DELAY = 9
local BLINK_TIME = 1.6

local function drawEyelids(w, h)
    local fraction = CurTime() % BLINK_DELAY / BLINK_TIME
    if fraction >= 1 then return end

    local closed = math.sin(fraction * math.pi) * math.min(current.drowsy, 1)
    local lid = math.ceil(h * 0.5 * closed)
    local soft = h * 0.2 * closed

    surface.SetDrawColor(0, 0, 0, 255)
    surface.DrawRect(0, 0, w, lid)
    surface.DrawRect(0, h - lid, w, lid)

    surface.SetMaterial(gradientUp)
    surface.DrawTexturedRect(0, lid, w, soft)
    surface.SetMaterial(gradientDown)
    surface.DrawTexturedRect(0, h - lid - soft, w, soft)
end

hook.Add("HUDPaintBackground", "KAHS_HUDPaintBackground", function()
    local w, h = ScrW(), ScrH()

    if current.specks_amount > 0.01 then
        drawSpecks(w, h)
    end

    if current.glow_amount > 0.01 then
        local color = colors.glow

        surface.SetMaterial(vignette)
        surface.SetDrawColor(color.r, color.g, color.b, 255 * current.glow_amount * (0.85 + math.sin(CurTime() * 0.8) * 0.15))
        surface.DrawTexturedRect(0, 0, w, h)
    end

    if current.breathe > 0.01 then
        surface.SetMaterial(vignette)
        surface.SetDrawColor(0, 0, 0, 255 * current.breathe * (0.5 + math.sin(CurTime() * 1.8) * 0.5))
        surface.DrawTexturedRect(0, 0, w, h)
    end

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

    -- on top of everything else
    if current.drowsy > 0.01 then
        drawEyelids(w, h)
    end
end)

-- shaking in bursts. Only the view, so it doesn't move your aim
-- changed in place like the view sway does, so other hooks still run
hook.Add("CalcView", "KAHS_Shiver", function(client, origin, angles)
    if current.shiver < 0.01 then return end

    local t = CurTime()
    local burst = math.max(0, math.sin(t * 1.1) + math.sin(t * 0.43) * 0.6)
    local amount = current.shiver * burst * 0.25

    angles.p = angles.p + math.sin(t * 53) * amount
    angles.r = angles.r + math.sin(t * 47 + 1) * amount * 1.5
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
