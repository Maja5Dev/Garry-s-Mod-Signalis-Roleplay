
ix.option.Add("dynamicLightEnabled", ix.type.bool, true, {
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

-- models are lit when they're drawn, so for them it can be different in every view
hook.Add("PreDrawOpaqueRenderables", "KVE_DynamicLight_PreDrawOpaqueRenderables", function(bDepth, bSkybox, b3DSkybox)
    if bDepth or bSkybox or b3DSkybox or !light then return end

    local bMirror, distance = isMirrorView()

    if bMirror and distance < MIRROR_DISTANCE then
        lastMirrorFrame = FrameNumber()
    end

    light.nomodel = bMirror
end)

-- they're the last thing that's drawn, it's turned on again in the next frame
hook.Add("PreDrawViewModels", "KVE_DynamicLight_PreDrawViewModels", function()
    if light then
        light.nomodel = true
    end
end)
