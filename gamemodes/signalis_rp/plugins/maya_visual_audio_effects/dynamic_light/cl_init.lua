
ix.option.Add("dynamicLightEnabled", ix.type.bool, true, {
    category = "Visual Effects"
})

-- off: the weapon and hands stay as dark as the place you are in
ix.option.Add("dynamicLightWeapons", ix.type.bool, true, {
    category = "Visual Effects"
})

local function CalcDlightSize(size, pos)
    local dist = LocalPlayer():GetPos():Distance(pos)
    return math.Clamp(size - (dist / 6), 0, size)
end

local function create_dlight(ent, tab, calcsize)
    local pos = ent:GetShootPos()
    local dlight = DynamicLight(ent:EntIndex())
    if dlight then
        dlight.pos = pos
        dlight.r = 0
        dlight.g = 0
        dlight.b = 0
        dlight.brightness = 5
        dlight.Decay = 1000
        dlight.Size = 500
        dlight.DieTime = CurTime() + 1

        for k,v in pairs(tab) do
            if calcsize and (k == "Size") then
                dlight[k] = CalcDlightSize(v, pos)
            else
                dlight[k] = v
            end
        end
    end

    return dlight
end

-- mirrors further away than this don't turn the light off
local MIRROR_DISTANCE = 512

local light
local lastMirrorFrame = -1

-- The game draws mirrors into the reflection texture of the water, from eyes that are on the other side of the mirror.
-- For water they're right below the real ones.
local function isMirrorView()
    local target = render.GetRenderTarget()
    if !target or !target:GetName():lower():find("reflection", 1, true) then return false end

    local offset = EyePos() - MainEyePos()

    return offset:Length2DSqr() > 1, offset:Length() / 2
end

local function CreateDynamicLight()
    local client = LocalPlayer()

    light = nil

    if IsValid(client) and ix.option.Get("dynamicLightEnabled", true) then
        -- the dark comes closer when you're losing your mind
        local sanity = ix.plugin.Get("maya_sanity")

        light = create_dlight(client, {
            r = 35,
            g = 35,
            b = 35,
            Size = 256 * (sanity and sanity:GetNearLightScale() or 1),
            brightness = 2,
            nomodel = false,
            -- The world is only lit once per frame, for all views together. So it can't be left out of just the mirror
            noworld = lastMirrorFrame >= FrameNumber() - 1
        })
    end
end

hook.Add("Think", "KVE_CreateDynamicLight_Think", CreateDynamicLight)

-- The weapon and hands without the light. Turning the light off for only them makes them flicker, because the game reuses the
-- lighting within a frame. So the lighting is measured without the light before anything is drawn, and they're drawn with that.

-- in the order of the BOX_ enums
local DIRECTIONS = {
    [0] = Vector(1, 0, 0), Vector(-1, 0, 0),
    Vector(0, 1, 0), Vector(0, -1, 0),
    Vector(0, 0, 1), Vector(0, 0, -1)
}
-- so it doesn't jump when you walk from one place to another
local SMOOTHING = 8

local lighting
local lastMeasure = -1
local bOverriding = false

local function stopOverride()
    if !bOverriding then return end

    bOverriding = false
    render.SuppressEngineLighting(false)
end

local function startOverride()
    if !light or !lighting or ix.option.Get("dynamicLightWeapons", true) then return end

    bOverriding = true
    render.SuppressEngineLighting(true)
    render.SetLocalModelLights()

    for i = 0, 5 do
        local color = lighting[i]
        render.SetModelLighting(i, color.x, color.y, color.z)
    end
end

local function measureLighting()
    if lastMeasure == FrameNumber() then return end

    -- the last frame was too long ago to continue from it
    local bContinue = lighting and lastMeasure == FrameNumber() - 1
    local pos = LocalPlayer():EyePos()
    local fraction = math.min(FrameTime() * SMOOTHING, 1)

    lastMeasure = FrameNumber()
    lighting = lighting or {}
    light.nomodel = true

    for i = 0, 5 do
        local color = render.ComputeLighting(pos, DIRECTIONS[i])
        lighting[i] = bContinue and LerpVector(fraction, lighting[i], color) or color
    end

    light.nomodel = false
end

-- models are lit when they're drawn, so for them it can be different in every view
hook.Add("PreDrawOpaqueRenderables", "KVE_DynamicLight_PreDrawOpaqueRenderables", function(bDepth, bSkybox, b3DSkybox)
    stopOverride()

    if !light then return end

    -- has to be the first thing in the frame, whatever is drawn first
    if !ix.option.Get("dynamicLightWeapons", true) then
        measureLighting()
    end

    -- bSkybox is also true for the normal view whenever the 2D sky could be visible
    if bDepth or b3DSkybox then return end

    local bMirror, distance = isMirrorView()

    if bMirror and distance < MIRROR_DISTANCE then
        lastMirrorFrame = FrameNumber()
    end

    light.nomodel = bMirror
end)

-- the hands are drawn after the PostDrawViewModel hooks, so they need their own
hook.Add("PreDrawViewModel", "KVE_DynamicLight_PreDrawViewModel", function() startOverride() end)
hook.Add("PostDrawViewModel", "KVE_DynamicLight_PostDrawViewModel", function() stopOverride() end)
hook.Add("PreDrawPlayerHands", "KVE_DynamicLight_PreDrawPlayerHands", function() startOverride() end)
hook.Add("PostDrawPlayerHands", "KVE_DynamicLight_PostDrawPlayerHands", function() stopOverride() end)
-- the ones above are skipped when a weapon hides its model
hook.Add("PreDrawHUD", "KVE_DynamicLight_PreDrawHUD", stopOverride)

-- it's not used anymore, but a lua refresh would keep the old one running
hook.Remove("PreDrawViewModels", "KVE_DynamicLight_PreDrawViewModels")
