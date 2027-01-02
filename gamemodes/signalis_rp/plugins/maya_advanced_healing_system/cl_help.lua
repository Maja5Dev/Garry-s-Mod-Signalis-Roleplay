
-- Help -> Health: your current conditions, and every condition with what treats it

local PLUGIN = PLUGIN

local descriptionColor = Color(200, 200, 200)
local traitColor = Color(237, 50, 28)

-- medicine keys from healed_by/reduced_by to readable names
local function GetTreatmentNames(list)
    local names = {}

    for _, v in ipairs(list or {}) do
        if v == "time" then
            table.insert(names, L("kahsHelpTime"))
        elseif v == "sleeping" then
            table.insert(names, L("kahsHelpSleeping"))
        elseif v == "company" then
            table.insert(names, L("kahsHelpCompany"))
        elseif SH_KAHS_MEDICAMENTS[v] then
            table.insert(names, SH_KAHS_MEDICAMENTS[v].name)
        end
    end

    return names
end

local function GetStatusTraits(status)
    local traits = {}

    if status.speed_mul and status.speed_mul < 1 then
        table.insert(traits, L("kahsHelpSlows", math.Round(status.speed_mul * 100)))
    elseif status.speed_mul and status.speed_mul > 1 then
        table.insert(traits, L("kahsHelpSpeedsUp", math.Round(status.speed_mul * 100)))
    end

    if status.no_sprint then table.insert(traits, L("kahsHelpNoSprint")) end
    if status.no_jump then table.insert(traits, L("kahsHelpNoJump")) end
    if status.aim_sway then table.insert(traits, L("kahsHelpAimSway")) end
    if status.no_two_handed and ix.config.Get("AdvancedHealingSystemBrokenArmNoRifles", true) then table.insert(traits, L("kahsHelpNoTwoHanded")) end
    -- no point warning about blood loss or infection if they're turned off
    if status.bleeds and KAHS_IsStatusAllowed("bloodloss") then table.insert(traits, L("kahsHelpBleeds")) end
    if status.can_get_infected and KAHS_IsStatusAllowed("infection") then table.insert(traits, L("kahsHelpInfects")) end
    if status.health_drop_by then table.insert(traits, L("kahsHelpLethal")) end
    if status.progressive then table.insert(traits, L("kahsHelpProgressive")) end
    if status.contagious then table.insert(traits, L("kahsHelpContagious")) end
    if status.coughs then table.insert(traits, L("kahsHelpCoughs")) end
    if status.stamina_mul and status.stamina_mul > 1 then table.insert(traits, L("kahsHelpStamina")) end

    if status.causes then
        for causedName in pairs(status.causes) do
            local caused = SH_KAHS_HEALTH_STATUSES[causedName]

            if KAHS_IsStatusAllowed(causedName) and KAHS_KnowsStatus(LocalPlayer(), causedName) then
                table.insert(traits, L("kahsHelpCauses", L(caused and caused.name or causedName)))
            end
        end
    end

    return table.concat(traits, ", ")
end

local function AddLabel(parent, text, font, color)
    local label = parent:Add("DLabel")
    label:SetFont(font)
    label:SetText(text)
    label:SetTextColor(color)
    label:SetMouseInputEnabled(false)
    label:SetWrap(true)
    label:SetAutoStretchVertical(true)
    label:Dock(TOP)

    return label
end

local function AddHeader(container, text)
    local header = container:Add("DLabel")
    header:SetFont("ixMediumFont")
    header:SetText(text)
    header:SetTextColor(ix.config.Get("color"))
    header:SetExpensiveShadow(1, color_black)
    header:Dock(TOP)
    header:DockMargin(0, 8, 0, 4)
    header:SizeToContents()
end

-- hStatus is the status the player has, or just {name = id} for the reference
function PLUGIN:AddHealthHelpRow(container, hStatus)
    local status = SH_KAHS_HEALTH_STATUSES[hStatus.name]
    local icon, color = KAHS_GetHealthStatusIcon(hStatus)

    local row = container:Add("DPanel")
    row:Dock(TOP)
    row:DockMargin(0, 0, 0, 4)
    row:DockPadding(60, 6, 8, 6)

    row.Paint = function(panel, width, height)
        Schema.ui.DrawRow(width, height, color)

        KAHS_DrawHealthStatusIcon(icon, 12, 8, 36, color)
    end

    local labels = {}
    local identified = hStatus.identified != false
    local name, description = KAHS_GetStatusDisplay(hStatus)

    local title = AddLabel(row, L(name), "ixMediumLightFont", color_white)
    title:SetWrap(false)
    title:SetAutoStretchVertical(false)
    title:SizeToContentsY()
    table.insert(labels, title)

    -- time left for the ones you have, unknown ones only show if they bleed
    if (identified and (hStatus.stopsIn or hStatus.infected)) or hStatus.bleeding then
        local timeLeft = title:Add("DLabel")
        timeLeft:SetFont("ixSmallFont")
        timeLeft:SetTextColor(color)
        timeLeft:Dock(RIGHT)

        timeLeft.Think = function(panel)
            local text = {}

            if hStatus.stopsIn and identified then
                table.insert(text, string.FormattedTime(math.max(0, math.Round(hStatus.stopsIn - CurTime())), "%02i:%02i"))
            end

            if hStatus.bleeding then table.insert(text, L("kahsBleeding")) end
            if hStatus.infected and identified then table.insert(text, L("kahsInfected")) end

            text = table.concat(text, ", ")

            -- resizing it lays out the whole row again
            if panel.lastText != text then
                panel.lastText = text
                panel:SetText(text)
                panel:SizeToContents()
            end
        end
    end

    if description and isstring(description) then
        table.insert(labels, AddLabel(row, L(description), "ixSmallFont", descriptionColor))
    end

    -- you don't know what it is, so you don't know what treats it either
    if !identified then
        table.insert(labels, AddLabel(row, L("kahsHelpUndiagnosed"), "ixSmallFont", traitColor))
    else
        local healedBy = GetTreatmentNames(status.healed_by)
        local reducedBy = GetTreatmentNames(status.reduced_by)

        if #healedBy > 0 then
            table.insert(labels, AddLabel(row, L("kahsHelpHealedBy", table.concat(healedBy, ", ")), "ixSmallFont", color_white))
        end

        if #reducedBy > 0 then
            table.insert(labels, AddLabel(row, L("kahsHelpTreatedBy", table.concat(reducedBy, ", ")), "ixSmallFont", color_white))
        end

        if #healedBy == 0 and #reducedBy == 0 then
            table.insert(labels, AddLabel(row, L("kahsHelpUntreatable"), "ixSmallFont", color_white))
        end

        local traits = GetStatusTraits(status)
        if traits != "" then
            table.insert(labels, AddLabel(row, traits, "ixSmallFont", traitColor))
        end
    end

    -- the labels only know their height once they wrapped, so the row follows them
    row.PerformLayout = function(panel, width, height)
        local _, top, _, bottom = panel:GetDockPadding()
        local tall = top + bottom

        for _, label in ipairs(labels) do
            tall = tall + label:GetTall()
        end

        tall = math.max(tall, 52)

        if height != tall then
            panel:SetTall(tall)
        end
    end
end

function PLUGIN:BuildHealthHelp(container)
    container:Clear()

    local info = container:Add("DLabel")
    info:SetFont("ixSmallFont")
    info:SetText(L("kahsHelpInfo"))
    info:SetContentAlignment(5)
    info:SetTextColor(color_white)
    info:SetExpensiveShadow(1, color_black)
    info:Dock(TOP)
    info:DockMargin(0, 0, 0, 8)
    info:SizeToContents()
    info:SetTall(info:GetTall() + 16)

    info.Paint = function(_, width, height)
        derma.SkinFunc("PaintNoticeBackground", info, width, height, derma.GetColor("Info", info))
    end

    -- what you have right now
    AddHeader(container, L("kahsHelpCurrent"))

    local active = {}
    for _, v in pairs(LocalHealthStatuses) do
        if SH_KAHS_HEALTH_STATUSES[v.name] and (!v.stopsIn or v.stopsIn > CurTime()) then
            table.insert(active, v)
        end
    end

    if #active == 0 then
        local none = container:Add("DLabel")
        none:SetFont("ixSmallFont")
        none:SetText(L("kahsNoConditions"))
        none:SetTextColor(descriptionColor)
        none:Dock(TOP)
        none:DockMargin(8, 0, 0, 4)
        none:SizeToContents()
    end

    for _, v in ipairs(active) do
        self:AddHealthHelpRow(container, v)
    end

    -- every condition, grouped by category
    AddHeader(container, L("kahsHelpReference"))

    local byCategory = {}
    for id, status in pairs(SH_KAHS_HEALTH_STATUSES) do
        -- turned off in the config, nobody can get it
        if !KAHS_IsStatusAllowed(id) then continue end

        -- only what you've learned about, from being diagnosed or from training
        if !KAHS_KnowsStatus(LocalPlayer(), id) then continue end

        local category = status.category or "kahsCategoryOther"

        byCategory[category] = byCategory[category] or {}
        table.insert(byCategory[category], id)
    end

    local order = table.Copy(KAHS_CATEGORIES)
    for category in SortedPairs(byCategory) do
        if !table.HasValue(order, category) then
            table.insert(order, category)
        end
    end

    for _, category in ipairs(order) do
        local ids = byCategory[category]

        if ids then
            table.sort(ids, function(a, b)
                return SH_KAHS_HEALTH_STATUSES[a].name < SH_KAHS_HEALTH_STATUSES[b].name
            end)

            local header = container:Add("DLabel")
            header:SetFont("ixMediumLightFont")
            header:SetText(L(category))
            header:SetTextColor(color_white)
            header:SetExpensiveShadow(1, color_black)
            header:Dock(TOP)
            header:DockMargin(0, 6, 0, 4)
            header:SizeToContents()

            for _, id in ipairs(ids) do
                self:AddHealthHelpRow(container, {name = id})
            end
        end
    end
end

function PLUGIN:PopulateHelpMenu(tabs)
    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

    tabs["health"] = function(container)
        self:BuildHealthHelp(container)
    end
end
