
include("sh_config.lua")
include("cl_health_view.lua")
include("cl_effects.lua")
include("cl_help.lua")

-- healing finihsed
net.Receive("kahs_heal", function(len)
	if HealthStatusFrame and IsValid(HealthStatusFrame) then
		HealthStatusFrame:Remove()
	end

	if KAHS_IsHealthTabOpen() then
		ix.gui.menu:Remove()
	end
end)

net.Receive("kahs_viewHealthMenu", function(len)
    local htab = net.ReadTable()
    local target = net.ReadEntity()

	-- already looking at it in the tab menu
	if target == LocalPlayer() and KAHS_IsHealthTabOpen() then
		KAHS_SetLocalStatuses(htab)
		return
	end

	OpenHealthStatusView(htab, target)
end)

-- server sends our statuses whenever they change, keeps the hud icons up to date
net.Receive("kahs_sync", function(len)
    KAHS_SetLocalStatuses(net.ReadTable())
end)

-- reasons that tell how one status led to another
local vagueReasons = {
    kahsReasonInfected = true,
    kahsReasonWorsened = true,
    kahsReasonCausedBy = true
}

local function GetLocalStatus(statusName)
    for _, v in ipairs(LocalHealthStatuses) do
        if v.name == statusName then
            return v
        end
    end

    -- not on us anymore, go by what we know
    return {name = statusName, identified = KAHS_KnowsStatus(LocalPlayer(), statusName)}
end

-- what we call one of our statuses, the symptom until we know it
function KAHS_GetLocalStatusName(statusName)
    return L((KAHS_GetStatusDisplay(GetLocalStatus(statusName))))
end

-- why we just got new statuses, one line per cause
net.Receive("kahs_reasons", function(len)
    local reasons = net.ReadTable()

    if !ix.option.Get("kahsStatusMessages", true) then return end

    for _, v in ipairs(reasons) do
        -- arguments can be phrases too, like body parts, status keys become what we call them
        local args = {}
        for i = 2, #v.reason do
            local arg = v.reason[i]
            args[#args + 1] = SH_KAHS_HEALTH_STATUSES[arg] and KAHS_GetLocalStatusName(arg) or L(arg)
        end

        local names = {}
        local allKnown = true

        for _, statusName in ipairs(v.statuses) do
            local name = KAHS_GetLocalStatusName(statusName)
            allKnown = allKnown and GetLocalStatus(statusName).identified != false

            if !table.HasValue(names, name) then
                names[#names + 1] = name
            end
        end

        -- "your wound got infected" would give away what a fever is
        local reason = v.reason[1]
        if !allKnown and vagueReasons[reason] then
            reason, args = "kahsReasonFeelWorse", {}
        end

        chat.AddText(Color(237, 50, 28), L("kahsChatPrefix"), Color(225, 228, 220),
            L("kahsReasonLine", L(reason, unpack(args)), table.concat(names, ", ")))
    end
end)

local percentUse = 0
local percentDelay = 0
hook.Add("HUDDrawTargetID", "AdvancedHealingSystem_HUDDrawTargetID", function()
    if not ix.config.Get("AdvancedHealingSystemEnabled", true) then
        return
    end

    local client = LocalPlayer()
    if client:GetNetVar("kahsDowned") then return end

    local tr = util.TraceLine({
        start = LocalPlayer():EyePos(),
        endpos = LocalPlayer():EyePos() + EyeAngles():Forward() * 100,
        filter = client
    })

    local entity = tr.Entity
    local isDowned = false

    -- someone downed is a ragdoll, corpses have an owner too so make sure it's the body they're in
    if IsValid(entity) and entity:IsRagdoll() then
        local owner = entity:GetNetVar("player")

        if IsValid(owner) and owner:GetNetVar("kahsDowned") == entity:EntIndex() then
            entity = owner
            isDowned = true
        end
    end

    -- bodies on the floor are further from your eyes
    if tr.Hit and (isDowned or tr.Fraction <= 0.7) and IsValid(entity) and entity:IsPlayer() and entity:Alive() and entity:Team() != TEAM_SPECTATOR then
        local clr = Color(ix.config.Get("color").r, ix.config.Get("color").g, ix.config.Get("color").b, 100)

        if entity != LocalPlayer() then
            clr.a = 220
        end

        draw.SimpleText(L("kahsHoldToExamine"), "ix3D2DMediumFont", ScrW() / 2, ScrH() - 60, clr, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

        if percentDelay < CurTime() then
            if client:KeyDown(IN_USE) then
                -- ~2 seconds no matter the fps
                percentUse = math.Clamp(percentUse + FrameTime() * 50, 1, 100)

                -- filled up piece by piece, like the bars in the corner
                local ui = Schema.ui
                local x, y, w, h = ScrW() / 2 - 120, ScrH() - 46, 240, 14
                local filled = (w - 6) * percentUse / 100

                ui.DrawBox(x, y, w, h, ui.black, ui.line, 4)
                surface.SetDrawColor(clr)

                for offset = 0, filled - 1, 8 do
                    surface.DrawRect(x + 3 + offset, y + 3, math.min(6, filled - offset), h - 6)
                end

                if percentUse == 100 then
                    percentUse = 0

                    net.Start("kahs_viewHealthMenu")
                        net.WriteEntity(entity)
                    net.SendToServer()

                    percentDelay = CurTime() + 3
                end
            else
                percentUse = math.Clamp(percentUse - FrameTime() * 200, 1, 100)
            end
        end
    end
end)

-- someone could get them up or finish them off before they answer
local function downedQuery(text, ...)
    local query = Derma_Query(text, L("kahsDownedChoiceTitle"), ...)

    query.Think = function(self)
        if !LocalPlayer():Alive() or !LocalPlayer():GetNetVar("kahsDowned") then
            self:Remove()
        end
    end
end

local function openDownedChoice()
    local function answer(choice)
        return function()
            net.Start("kahs_downed_choice")
                net.WriteUInt(choice, 2)
            net.SendToServer()
        end
    end

    local options = {
        L("kahsDownedStay"), answer(KAHS_DOWNED_STAY),
        L("kahsDownedDie"), answer(KAHS_DOWNED_DIE)
    }

    -- the server can turn this one off
    local ignoreTime = ix.config.Get("AdvancedHealingSystemDownedIgnoreTime", 180)
    if ignoreTime > 0 then
        table.insert(options, L("kahsDownedIgnore", math.Round(ignoreTime / 60, 1)))
        table.insert(options, answer(KAHS_DOWNED_IGNORE))
    end

    -- there's no way back from this one, so ask again
    if ix.config.Get("AdvancedHealingSystemDownedPK", true) then
        table.insert(options, L("kahsDownedPK"))
        table.insert(options, function()
            downedQuery(L("kahsDownedPKConfirm"),
                L("kahsDownedPKYes"), answer(KAHS_DOWNED_PK),
                L("kahsDownedPKNo"), openDownedChoice
            )
        end)
    end

    downedQuery(L("kahsDownedChoice"), unpack(options))
end

-- whether they accept being downed, only sent if the server lets them choose
net.Receive("kahs_downed_choice", openDownedChoice)

-- tells you why you can't move and how long it lasts
hook.Add("HUDPaint", "KAHS_DownedHUD", function()
    local client = LocalPlayer()
    if !client:Alive() or !client:GetNetVar("kahsDowned") then return end

    local x, y = ScrW() / 2, ScrH() * 0.7
    local downedUntil = client:GetLocalVar("kahsDownedUntil")

    draw.SimpleTextOutlined(L("kahsDowned"), "ixMediumFont", x, y, Color(237, 50, 28), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
    draw.SimpleTextOutlined(L("kahsDownedHelp"), "ixSmallFont", x, y + 32, Color(225, 228, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)

    if downedUntil then
        local timeLeft = string.FormattedTime(math.max(0, math.Round(downedUntil - CurTime())), "%02i:%02i")

        draw.SimpleTextOutlined(L("kahsDownedTime", timeLeft), "ixSmallFont", x, y + 56, Color(225, 228, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
    end
end)
