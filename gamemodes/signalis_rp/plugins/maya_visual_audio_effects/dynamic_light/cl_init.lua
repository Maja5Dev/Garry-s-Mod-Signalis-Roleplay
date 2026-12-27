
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
end

local function CreateDynamicLight()
    local client = LocalPlayer()

    if IsValid(client) and ix.option.Get("dynamicLightEnabled", true) then
        -- the dark comes closer when you're losing your mind
        local sanity = ix.plugin.Get("maya_sanity")

        create_dlight(client, {
            r = 35,
            g = 35,
            b = 35,
            Size = 256 * (sanity and sanity:GetNearLightScale() or 1),
            brightness = 2
        })
    end
end

hook.Add("Think", "KVE_CreateDynamicLight_Think", CreateDynamicLight)
