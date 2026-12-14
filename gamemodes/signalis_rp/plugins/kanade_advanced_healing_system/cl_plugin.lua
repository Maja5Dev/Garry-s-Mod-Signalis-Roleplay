
include("sh_config.lua")
include("cl_health_view.lua")

-- healing finihsed
net.Receive("kahs_heal", function(len)
	if HealthStatusFrame and IsValid(HealthStatusFrame) then
		HealthStatusFrame:Remove()
	end
end)

net.Receive("kahs_viewHealthMenu", function(ply)
    local htab = net.ReadTable()
    local target = net.ReadEntity()

    if !IsValid(target) then
	    OpenHealthStatusView(htab)
    end

	OpenHealthStatusView(htab, target)
end)

local percentUse = 0
local percentDelay = 0
hook.Add("HUDDrawTargetID", "AdvancedHealingSystem_HUDDrawTargetID", function()
    if not ix.config.Get("AdvancedHealingSystemEnabled", true) then
        return
    end

    local client = LocalPlayer()

    local tr = util.TraceLine({
        start = LocalPlayer():EyePos(),
        endpos = LocalPlayer():EyePos() + EyeAngles():Forward() * 70,
        --filter = client
    })

    local entity = tr.Entity

    if tr.Hit and IsValid(entity) and entity:IsPlayer() and entity:Alive() and entity:Team() != TEAM_SPECTATOR then
        local clr = Color(ix.config.Get("color").r, ix.config.Get("color").g, ix.config.Get("color").b, 100)

        if entity != LocalPlayer() then
            clr.a = 220
        end

        draw.SimpleText("Hold use to examine", "ix3D2DMediumFont", ScrW() / 2, ScrH() - 60, clr, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

        if percentDelay < CurTime() then
            if client:KeyDown(IN_USE) then
                percentUse = math.Clamp(percentUse + 0.5, 1, 100)
                draw.SimpleText(tostring(math.Round(percentUse)), "ix3D2DMediumFont", ScrW() / 2, ScrH() - 24, clr, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

                if percentUse == 100 then
                    percentUse = 0

                    net.Start("kahs_viewHealthMenu")
                        net.WriteEntity(entity)
                    net.SendToServer()

                    percentDelay = CurTime() + 3
                end
            else
                percentUse = math.Clamp(percentUse -1, 1, 100)
            end
        end
    end
end)
