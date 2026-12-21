
hook.Add("EntityFireBullets", "KVE_BulletLight_EntityFireBullets", function(ent, data)
    if IsValid(ent) and ix.config.Get("bulletLightEnabled", true) then
        local tr = util.TraceLine({
            start = data.Src,
            endpos = data.Src + (data.Dir * 2147483647),
            filter = ent
        })
        if tr.Hit then
            local FireLight = ents.Create("light_dynamic")
            FireLight:SetKeyValue("distance", ix.config.Get("bulletLightRange", 100))
            FireLight:SetKeyValue("_light", ix.config.Get("bulletLightRed", 255) .. " " .. ix.config.Get("bulletLightGreen", 225) .. " " .. ix.config.Get("bulletLightBlue", 150))
            FireLight:SetPos(tr.HitPos)
            FireLight:Spawn()
            FireLight:Fire("Kill", "", 0.05)
        end
    end
end)
