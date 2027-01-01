
ix.option.Add("dynamicLightEnabled", ix.type.bool, true, {
    category = "Visual Effects"
})

-- off: the weapon and hands stay as dark as the place you are in
ix.option.Add("dynamicLightWeapons", ix.type.bool, true, {
    category = "Visual Effects"
})

-- The Light/Environment Editor addon gives all dynamic lights its own light style, and the number of that comes from the server.
-- When it's missing the addon uses 64, which is black, so none of the lights would show. 0 is the normal one.
ixDynamicLight = ixDynamicLight or DynamicLight

function DynamicLight(...)
    local dlight = ixDynamicLight(...)

    if dlight and GetGlobalInt("environment_lightstyle", 0) <= 0 then
        dlight.Style = 0
    end

    return dlight
end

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

local LIGHT_COLOR = 35

local light
local lightPos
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

        lightPos = client:GetShootPos()
        light = create_dlight(client, {
            pos = lightPos,
            r = LIGHT_COLOR,
            g = LIGHT_COLOR,
            b = LIGHT_COLOR,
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
-- a light that's right in the eyes is thousands of times brighter than this
local MAX_LIGHTING = 1
local HIDDEN_OFFSET = Vector(0, 0, 16384)

local lighting
-- how bright that is altogether, for the reflections
local brightness = 0
local lastMeasure = -1
local bOverriding = false

local function stopOverride()
    if !bOverriding then return end

    bOverriding = false
    render.SuppressEngineLighting(false)
end

-- the depth has no lighting
local DEPTH_FLAGS = bit.bor(STUDIO_SSAODEPTHTEXTURE, STUDIO_SHADOWDEPTHTEXTURE)

local function startOverride(flags)
    if flags and bit.band(flags, DEPTH_FLAGS) != 0 then return end
    if !light or !lighting or ix.option.Get("dynamicLightWeapons", true) then return end

    bOverriding = true
    render.SuppressEngineLighting(true)
    render.SetLocalModelLights()

    for i = 0, 5 do
        local color = lighting[i]
        render.SetModelLighting(i, color.x, color.y, color.z)
    end
end

-- The measured light has the dynamic lights in it, even the ones with nomodel or without a size. This one is right in the
-- eyes, so everything would be white. It has to be black and far away.
local function setLightHidden(bHidden)
    local color = bHidden and 0 or LIGHT_COLOR

    light.r = color
    light.g = color
    light.b = color
    light.pos = bHidden and lightPos + HIDDEN_OFFSET or lightPos
    light.nomodel = bHidden
end

local function measureSide(pos, side)
    local color = render.ComputeLighting(pos, DIRECTIONS[side])

    return Vector(math.min(color.x, MAX_LIGHTING), math.min(color.y, MAX_LIGHTING), math.min(color.z, MAX_LIGHTING))
end

local function measureLighting()
    if lastMeasure == FrameNumber() then return end

    -- the last frame was too long ago to continue from it
    local bContinue = lighting and lastMeasure == FrameNumber() - 1
    local pos = LocalPlayer():EyePos()
    local fraction = math.min(FrameTime() * SMOOTHING, 1)

    lastMeasure = FrameNumber()
    lighting = lighting or {}
    brightness = 0
    setLightHidden(true)

    for i = 0, 5 do
        local color = measureSide(pos, i)
        lighting[i] = bContinue and LerpVector(fraction, lighting[i], color) or color
        brightness = brightness + (lighting[i].x * 0.2126 + lighting[i].y * 0.7152 + lighting[i].z * 0.0722) / 6
    end

    setLightHidden(false)
end

concommand.Add("ix_dynamic_light_debug", function()
    if !light then
        print("The dynamic light is off")
        return
    end

    local pos = LocalPlayer():EyePos()

    print("Affects weapons:", ix.option.Get("dynamicLightWeapons", true), "Brightness on weapons:", brightness)

    for i = 0, 5 do
        print("Side " .. i)
        print("  with the light:", render.ComputeLighting(pos, DIRECTIONS[i]))
        setLightHidden(true)
        print("  without it:", render.ComputeLighting(pos, DIRECTIONS[i]))
        print("  other dynamic lights:", render.ComputeDynamicLighting(pos, DIRECTIONS[i]))
        setLightHidden(false)
        print("  on weapons:", lighting and lighting[i])
    end
end)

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

hook.Add("PreDrawViewModel", "KVE_DynamicLight_PreDrawViewModel", function(_, _, _, flags) startOverride(flags) end)
hook.Add("PreDrawPlayerHands", "KVE_DynamicLight_PreDrawPlayerHands", function(_, _, _, _, flags) startOverride(flags) end)
-- ARC9 draws the see-through parts and sights after the PostDrawViewModel hooks, so it only stops once everything is drawn
hook.Add("PreDrawEffects", "KVE_DynamicLight_PreDrawEffects", stopOverride)
-- the one above is skipped when a weapon hides its model
hook.Add("PreDrawHUD", "KVE_DynamicLight_PreDrawHUD", stopOverride)

-- ARC9 makes the reflections on weapons as bright as the place they're in, and it counts the light as well. It's the most
-- visible on the metal of the PolyArms ones.
local function wrapReflection(proxy, bScope)
    proxy.ixBind = proxy.ixBind or proxy.bind

    local bind = proxy.ixBind

    proxy.bind = function(self, mat, ent)
        bind(self, mat, ent)

        if !bOverriding or !IsValid(ent) or !ent.m_Arc9EnvMapTint then return end

        -- the same as in ARC9, only with the other brightness
        local amount = math.min(ent.m_Arc9EnvMapTint, brightness * 2, 1)

        if bScope then
            local weapon = LocalPlayer():GetActiveWeapon()
            if !IsValid(weapon) or !weapon.ARC9 then return end

            amount = amount * (1 - weapon:GetSightAmount() * 0.25)
        end

        mat:SetVector("$envmaptint", self.color * Lerp(amount, self.min, self.max))
    end
end

local function wrapReflections()
    for name, bScope in pairs({Arc9EnvMapTint = false, arc9_scope_alpha = true}) do
        if matproxy.ProxyList[name] then
            wrapReflection(matproxy.ProxyList[name], bScope)
        end

        -- materials that are already loaded have their own copy
        for _, proxy in pairs(matproxy.ActiveList) do
            if proxy.name == name then
                wrapReflection(proxy, bScope)
            end
        end
    end
end

wrapReflections()

-- they're not used anymore, but a lua refresh would keep the old ones running
hook.Remove("PreDrawViewModels", "KVE_DynamicLight_PreDrawViewModels")
hook.Remove("PostDrawViewModel", "KVE_DynamicLight_PostDrawViewModel")
hook.Remove("PostDrawPlayerHands", "KVE_DynamicLight_PostDrawPlayerHands")
