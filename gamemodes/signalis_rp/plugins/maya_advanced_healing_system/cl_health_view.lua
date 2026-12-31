
local healthStatusFont = "Lucida Console"

surface.CreateFont("HealthStatusView1", {
    font = healthStatusFont,
    size = 24,
    extended = true,
    antialias = false,
    weight = 800
})

surface.CreateFont("HealthStatusView2", {
    font = healthStatusFont,
    size = 19,
    extended = true,
    antialias = false,
    weight = 800
})

surface.CreateFont("HealthStatusView3", {
    font = healthStatusFont,
    size = 16,
    extended = true,
    antialias = false,
    weight = 800
})

-- sizes are for 1080p, this makes them fit the resolution and the interface size option
local function S(size)
    return ix.util.UIScale(size)
end

-- the ones above stay the same size for everything else that uses them. Runs again when the size changes
function KAHS_CreateFonts()
    for i, size in ipairs({24, 19, 16}) do
        surface.CreateFont("HealthStatusScaled" .. i, {
            font = healthStatusFont,
            size = S(size),
            extended = true,
            antialias = false,
            weight = 800
        })
    end
end

local bgFrameColor = Color(14,11,12,250)
local bgRowColor = Color(30,22,22)

local orangeColor = Color(237,50,28)

local redColor = Color(170,25,30)
local cyanColor = Color(30,170,215)
local whiteColor = Color(225,228,220)
local lineColor = Color(105,98,98)

local bleedingColor = Color(235, 50, 55)
local infectedColor = Color(110, 200, 90)

-- every icon from KAHS_ICONS in sh_plugin.lua
local healthStatusMaterials = {}
for _, name in ipairs(KAHS_ICONS) do
    healthStatusMaterials[name] = Material("kahs/" .. name .. ".png", "smooth mips")
end

-- mind related icons get the calmer colour
local mindIcons = {mood = true, eye = true}

local roleplayStatuses = {"depression", "sadness"}

LocalHealthStatuses = LocalHealthStatuses or {}

local function IsHealthStatusActive(v)
    return not v.stopsIn or v.stopsIn > CurTime()
end

-- unknown statuses only show their symptom, you can't tell how long they last or if they're infected
local function IsIdentified(v)
    return v.identified != false
end

-- level and direction of a status that has no timer, nil for the others
local function GetLevelText(v)
    if not v.level then return end

    local arrow = v.trend == 1 and " ▲" or v.trend == -1 and " ▼" or ""

    return v.level .. "%" .. arrow
end

-- the icon comes from the status, the colour says if it's bleeding or infected
local function GetHealthStatusIcon(v)
    local status = SH_KAHS_HEALTH_STATUSES[v.name]
    local icon = status and (IsIdentified(v) and status.icon or status.symptom_icon)
    icon = healthStatusMaterials[icon] and icon or "other"

    if v.bleeding or icon == "bleeding" then
        return icon, bleedingColor
    elseif (v.infected and IsIdentified(v)) or icon == "infected" then
        return icon, infectedColor
    elseif mindIcons[icon] then
        return icon, cyanColor
    end

    return icon, orangeColor
end

local function DrawHealthStatusIcon(icon, x, y, size, color)
    surface.SetMaterial(healthStatusMaterials[icon])
    surface.SetDrawColor(color)
    surface.DrawTexturedRect(x, y, size, size)
end

-- the help tab draws the same icons
KAHS_GetHealthStatusIcon = GetHealthStatusIcon
KAHS_DrawHealthStatusIcon = DrawHealthStatusIcon

local function PlayHealthStatusSound(name)
    surface.PlaySound("kahs/" .. name .. ".wav")
end

-- the same boxes as in the other menus, see schema/cl_skin.lua
local function DrawHealthStatusBox(x, y, w, h, color, outline)
    Schema.ui.DrawBox(x, y, w, h, color, outline, 6)
end

-- white title tag like the in-game menus
local function DrawHealthStatusTag(text, x, y, w, color)
    surface.SetDrawColor(color)
    surface.DrawRect(x, y, w, S(20))
    draw.SimpleText(text, "HealthStatusScaled3", x + w / 2, y + S(10), bgFrameColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function StyleHealthStatusButton(button, color, sound)
    button:SetFont("HealthStatusScaled3")

    button.Paint = function(self, w, h)
        local active = self:IsEnabled() and self.Hovered

        DrawHealthStatusBox(0, 0, w, h, active and color or bgFrameColor, self:IsEnabled() and color or lineColor)
        self:SetTextColor(active and bgFrameColor or (self:IsEnabled() and color or lineColor))
    end

    local oldCursorEntered = button.OnCursorEntered
    button.OnCursorEntered = function(self)
        if self:IsEnabled() then surface.PlaySound("eternalis/signalis_ui/select.wav") end
        if oldCursorEntered then oldCursorEntered(self) end
    end

    button.OnDepressed = function()
        surface.PlaySound("eternalis/signalis_ui/confirm.wav")
    end
end

local function StyleHealthStatusScroller(scroller)
    local bar = scroller:GetVBar()
    bar:SetWide(S(8))
    bar:SetHideButtons(true)
    bar.Paint = function(self, w, h)
        surface.SetDrawColor(bgRowColor)
        surface.DrawRect(2, 0, w - 2, h)
    end
    bar.btnGrip.Paint = function(self, w, h)
        surface.SetDrawColor(self.Hovered and ix.config.Get("color") or lineColor)
        surface.DrawRect(2, 0, w - 2, h)
    end
end

-- condition monitor with a heartbeat line
local function PaintHealthStatusMonitor(w, h, healthStatuses)
    local condition, color = "kahsNominal", cyanColor

    for k,v in pairs(healthStatuses) do
        local status = SH_KAHS_HEALTH_STATUSES[v.name]

        -- a trace of a progressive status is still fine
        if status and IsHealthStatusActive(v) and (v.level or 100) >= 10 then
            if v.bleeding or status.can_kill then
                condition, color = "kahsCritical", redColor
                break
            end

            condition, color = "kahsImpaired", orangeColor
        end
    end

    DrawHealthStatusBox(0, 0, w, h, color, whiteColor)

    local scroll = CurTime() * (condition == "kahsCritical" and 110 or 55)
    local lastX, lastY = 0, h / 2
    surface.SetDrawColor(255, 255, 255, 120)

    for x = 3, w, 3 do
        local beat = (x + scroll) % 96
        local y = h / 2

        if beat < 6 then y = y - beat * 3
        elseif beat < 15 then y = y - 18 + (beat - 6) * 3.5
        elseif beat < 21 then y = y + 13.5 - (beat - 15) * 2.25
        end

        surface.DrawLine(lastX, lastY, x, y)
        lastX, lastY = x, y
    end

    DrawHealthStatusTag(string.upper(L(condition)), w - S(130), S(8), S(122), whiteColor)
end

-- mode 1 = roleplay statuses only, mode 2 = every status (staff)
local function OpenHealthStatusAddMenu(target, mode, healthStatuses)
    local ownedStatuses = {}

    for k,v in pairs(healthStatuses) do
        if IsHealthStatusActive(v) then
            ownedStatuses[v.name] = true
        end
    end

    local menu = DermaMenu()
    menu.Paint = function(self, w, h)
        DrawHealthStatusBox(0, 0, w, h, bgFrameColor, lineColor)
    end

    local statusList = roleplayStatuses
    if mode == 2 then
        statusList = table.GetKeys(SH_KAHS_HEALTH_STATUSES)
        table.sort(statusList)
    end

    for k,v in pairs(statusList) do
        local status = SH_KAHS_HEALTH_STATUSES[v]

        if status and not ownedStatuses[v] and KAHS_IsStatusAllowed(v) then
            local option = menu:AddOption(string.upper(status.name), function()
                net.Start("kahs_add_status")
                    net.WriteString(v)
                    net.WriteEntity(target)
                net.SendToServer()
            end)
            StyleHealthStatusButton(option, ix.config.Get("color"))
        end
    end

    if menu:ChildCount() == 0 then
        StyleHealthStatusButton(menu:AddOption(string.upper(L("kahsNothingToAdd"))), lineColor)
    end

    menu:Open()
end

-- the box around the view, same for the popup and the tab
local function PaintHealthStatusFrame(w, h, title)
    DrawHealthStatusBox(0, 0, w, h, bgFrameColor, lineColor)

    surface.SetDrawColor(ix.config.Get("color"))
    surface.DrawRect(S(6), S(46), S(6), h - S(62))
    surface.DrawRect(w - S(12), S(46), S(6), h - S(62))
    surface.DrawRect(S(20), S(17), w - S(40), S(14))

    DrawHealthStatusTag(string.upper(L(title)), w / 2 - S(80), S(14), S(160), whiteColor)
end

-- scanlines on top of everything
local function PaintHealthStatusScanlines(w, h)
    surface.SetDrawColor(0, 0, 0, 45)
    for y = 0, h, 3 do
        surface.DrawRect(0, y, w, 1)
    end
end

-- everything inside of the box
local function BuildHealthStatusView(parent, healthStatuses, target)
    local isSelf = target == LocalPlayer()

    if isSelf or LocalPlayer():IsStaff() then
        local bottomButtonsPanel = parent:Add("DPanel")
        bottomButtonsPanel:Dock(BOTTOM)
        bottomButtonsPanel:DockMargin(0, S(8), 0, 0)
        bottomButtonsPanel:SetTall(S(30))

        local addButton, addRPButton

        if LocalPlayer():IsStaff() then
            addButton = bottomButtonsPanel:Add("DButton")
            addButton:Dock(RIGHT)
            addButton:DockMargin(0, S(8), 0, 0)
            addButton:SetTall(S(30))
            addButton:SetText(string.upper(L("kahsAddStatus")))
            StyleHealthStatusButton(addButton, cyanColor)
            addButton.DoClick = function()
                OpenHealthStatusAddMenu(target, 2, healthStatuses)
            end
        end

        if isSelf and ix.config.Get("AdvancedHealingSystemPlayersControl", false) then
            addRPButton = bottomButtonsPanel:Add("DButton")
            addRPButton:Dock(LEFT)
            addRPButton:DockMargin(0, S(8), 0, 0)
            addRPButton:SetTall(S(30))
            addRPButton:SetText(string.upper(L("kahsAddRPStatus")))
            StyleHealthStatusButton(addRPButton, cyanColor)
            addRPButton.DoClick = function()
                OpenHealthStatusAddMenu(target, 1, healthStatuses)
            end
        end

        bottomButtonsPanel.PerformLayout = function(self, w, h)
            if IsValid(addButton) and IsValid(addRPButton) then
                addButton:SetWide((w - 8) / 2)
                addRPButton:SetWide((w - 8) / 2)

            elseif IsValid(addButton) then
                addButton:SetWide(w - 8)

            elseif IsValid(addRPButton) then
                addRPButton:SetWide(w - 8)
            end
        end
    end

    local monitor = parent:Add("DPanel")
    monitor:Dock(TOP)
    monitor:DockMargin(0, 0, 0, S(8))
    monitor:SetTall(S(72))
    monitor.Paint = function(self, w, h)
        PaintHealthStatusMonitor(w, h, healthStatuses)
    end

    local panel = parent:Add("DPanel")
    panel:Dock(FILL)
    panel:SetPaintBackground(false)

    local treatmentScroller = vgui.Create("DScrollPanel", panel)
    treatmentScroller:Dock(RIGHT)
    treatmentScroller:DockMargin(S(8), 0, 0, 0)
    treatmentScroller:SetWide(S(400))
    StyleHealthStatusScroller(treatmentScroller)

    local scroller = vgui.Create("DScrollPanel", panel)
    scroller:Dock(FILL)
    StyleHealthStatusScroller(scroller)

    local activeCount = 0

    for k,v in pairs(healthStatuses) do
        local status = SH_KAHS_HEALTH_STATUSES[v.name]

        if status and IsHealthStatusActive(v) then
            activeCount = activeCount + 1

            local healthStatusPanel = scroller:Add("DPanel")
            healthStatusPanel:Dock(TOP)
            healthStatusPanel:DockMargin(0, 0, 0, S(4))
            healthStatusPanel:SetHeight(S(64))

            local displayName = string.upper(L((KAHS_GetStatusDisplay(v))))

            -- staff still need to know what they're removing
            if not IsIdentified(v) and LocalPlayer():IsStaff() then
                displayName = displayName .. " [" .. string.upper(L(status.name)) .. "]"
            end

            healthStatusPanel.Paint = function(self, w, h)
                local icon, color = GetHealthStatusIcon(v)

                DrawHealthStatusBox(0, 0, w, h, bgRowColor, lineColor)
                DrawHealthStatusBox(S(6), S(6), S(52), S(52), bgFrameColor, color)
                DrawHealthStatusIcon(icon, S(14), S(14), S(36), color)

                draw.Text({
                    text = displayName,
                    font = "HealthStatusScaled1",
                    pos = {S(68), S(10)},
                    color = whiteColor,
                    xalign = TEXT_ALIGN_LEFT,
                    yalign = TEXT_ALIGN_TOP
                })

                local timeLeft = L(IsIdentified(v) and "kahsIndefinite" or "kahsUndiagnosed")

                if v.stopsIn and IsIdentified(v) then
                    timeLeft = string.FormattedTime(math.max(0, math.Round(v.stopsIn - CurTime())), "%02i:%02i")
                end

                if v.level and IsIdentified(v) then
                    timeLeft = GetLevelText(v)
                end

                if v.bleeding then
                    timeLeft = timeLeft .. ", " .. L("kahsBleeding")
                end

                if v.infected and IsIdentified(v) then
                    timeLeft = timeLeft .. ", " .. L("kahsInfected")
                end

                draw.Text({
                    text = string.upper(timeLeft),
                    font = "HealthStatusScaled2",
                    pos = {S(68), h - S(10)},
                    color = color,
                    xalign = TEXT_ALIGN_LEFT,
                    yalign = TEXT_ALIGN_BOTTOM
                })
            end

            if LocalPlayer():IsStaff() or (isSelf and ix.config.Get("AdvancedHealingSystemPlayersControl", false) and not status.noSelfRemove) then
                local removeButton = vgui.Create("DButton", healthStatusPanel)
                removeButton:Dock(RIGHT)
                removeButton:DockMargin(0, S(17), S(10), S(17))
                removeButton:SetWide(S(80))
                removeButton:SetText(string.upper(L("kahsRemove")))
                StyleHealthStatusButton(removeButton, redColor, "remove")
                removeButton.DoClick = function(self)
                    net.Start("kahs_remove_status")
                        net.WriteString(v.name)
                        net.WriteEntity(target)
                    net.SendToServer()

                    self:SetDisabled(true)
                end
            end
        end
    end

    if activeCount == 0 then
        local healthStatusPanel = scroller:Add("DPanel")
        healthStatusPanel:Dock(TOP)
        healthStatusPanel:SetHeight(S(64))

        healthStatusPanel.Paint = function(self, w, h)
            DrawHealthStatusBox(0, 0, w, h, bgRowColor, cyanColor)

            draw.Text({
                text = string.upper(L("kahsNoConditions")),
                font = "HealthStatusScaled1",
                pos = {w / 2, h / 2},
                color = cyanColor,
                xalign = TEXT_ALIGN_CENTER,
                yalign = TEXT_ALIGN_CENTER
            })
        end
    end

    -- medics can work out what the unknown symptoms really are
    local undiagnosed = 0
    for k,v in pairs(healthStatuses) do
        if SH_KAHS_HEALTH_STATUSES[v.name] and IsHealthStatusActive(v) and not IsIdentified(v) then
            undiagnosed = undiagnosed + 1
        end
    end

    -- a virus can be there without symptoms, so with it on anyone can be tested
    if (undiagnosed > 0 or KAHS_IsStatusAllowed("virus")) and KAHS_CanDiagnose(LocalPlayer()) then
        local hasTool = KAHS_GetDiagnosticBonus(LocalPlayer()) != nil

        local diagnoseButton = treatmentScroller:Add("DButton")
        diagnoseButton:Dock(TOP)
        diagnoseButton:DockMargin(0, 0, 0, S(8))
        diagnoseButton:SetTall(S(44))
        diagnoseButton:SetText(string.upper(L(hasTool and "kahsDiagnose" or "kahsNeedDiagnosticToolShort")))
        diagnoseButton:SetEnabled(hasTool)
        StyleHealthStatusButton(diagnoseButton, cyanColor)
        diagnoseButton.DoClick = function(self)
            net.Start("kahs_diagnose")
                net.WriteEntity(target)
            net.SendToServer()

            self:SetText("...")
            self:SetEnabled(false)
        end
    end

    -- every item uniqueID that counts as medicine
    local medicineItems = {}
    for k,v in pairs(SH_KAHS_MEDICAMENTS) do
        for _, itemID in ipairs(v.items or {}) do
            medicineItems[itemID] = true
        end
    end

    -- one row per item kind and label, the name comes from the item so relabeled bottles keep their lie
    local treatmentOptions = {}
    local optionByKey = {}

    local character = LocalPlayer():GetCharacter()
    if character then
        for _, item in pairs(character:GetInventory():GetItems()) do
            if medicineItems[item.uniqueID] and !item:GetData("empty") and !(ix.condition and ix.condition.IsBroken(item)) then
                local name = item:GetName()
                local key = item.uniqueID .. "|" .. name

                if optionByKey[key] then
                    optionByKey[key].count = optionByKey[key].count + 1
                else
                    optionByKey[key] = {id = item.id, name = name, count = 1}
                    table.insert(treatmentOptions, optionByKey[key])
                end
            end
        end
    end

    table.sort(treatmentOptions, function(a, b) return a.name < b.name end)

    for k,v in pairs(treatmentOptions) do
        local treatmentOption = treatmentScroller:Add("DPanel")
        treatmentOption:Dock(TOP)
        treatmentOption:DockMargin(0, 0, 0, S(4))
        treatmentOption:SetHeight(S(44))

        local optionText = string.upper(v.name) .. (v.count > 1 and " x" .. v.count or "")

        treatmentOption.Paint = function(self, w, h)
            DrawHealthStatusBox(0, 0, w, h, bgRowColor, lineColor)

            draw.Text({
                text = optionText,
                font = "HealthStatusScaled2",
                pos = {S(10), h / 2},
                color = whiteColor,
                xalign = TEXT_ALIGN_LEFT,
                yalign = TEXT_ALIGN_CENTER
            })
        end

        local treatButton = vgui.Create("DButton", treatmentOption)
        treatButton:Dock(RIGHT)
        treatButton:DockMargin(0, S(8), S(8), S(8))
        treatButton:SetWide(S(70))
        treatButton:SetText(string.upper(L("kahsUse")))
        StyleHealthStatusButton(treatButton, ix.config.Get("color"), "use")
        treatButton.DoClick = function(self)
            net.Start("kahs_heal")
                net.WriteUInt(v.id, 32)
                net.WriteEntity(target)
            net.SendToServer()

            treatButton:SetText("...")
            treatButton:SetDisabled(true)
        end
    end
end

function OpenHealthStatusView(healthStatuses, target, silent)
    if HealthStatusFrame and IsValid(HealthStatusFrame) then
        HealthStatusFrame:Remove()
    end

    target = IsValid(target) and target or LocalPlayer()
    healthStatuses = healthStatuses or {}

    local isSelf = target == LocalPlayer()

    if isSelf then
        LocalHealthStatuses = healthStatuses
    end

    HealthStatusFrame = vgui.Create("DFrame")
    HealthStatusFrame:SetSize(math.min(S(1100), ScrW() - 40), math.min(S(680), ScrH() - 40))
    HealthStatusFrame:Center()
    HealthStatusFrame:SetBackgroundBlur(true)
    HealthStatusFrame:SetDeleteOnClose(true)
    HealthStatusFrame:SetTitle("")
    HealthStatusFrame:ShowCloseButton(false)
    HealthStatusFrame:DockPadding(S(20), S(46), S(20), S(16))
    HealthStatusFrame.isSelf = isSelf

    HealthStatusFrame.Paint = function(self, w, h)
        Derma_DrawBackgroundBlur(self, self.startTime)
        PaintHealthStatusFrame(w, h, isSelf and "kahsDiagnostics" or "kahsPatient")
    end

    HealthStatusFrame.PaintOver = function(self, w, h)
        PaintHealthStatusScanlines(w, h)
    end
    HealthStatusFrame.startTime = SysTime()

    HealthStatusFrame.close = HealthStatusFrame:Add("DButton")
    HealthStatusFrame.close:Dock(BOTTOM)
    HealthStatusFrame.close:DockMargin(0, S(6), 0, 0)
    HealthStatusFrame.close:SetTall(S(30))
    HealthStatusFrame.close:SetText(string.upper(L("close")))
    StyleHealthStatusButton(HealthStatusFrame.close, ix.config.Get("color"), "close")
    HealthStatusFrame.close.DoClick = function()
        HealthStatusFrame:Close()
    end

    BuildHealthStatusView(HealthStatusFrame, healthStatuses, target)

    HealthStatusFrame:MakePopup()

    if not silent then
        PlayHealthStatusSound("open")
    end
end

-- the same view as a tab in the tab menu, always shows our own statuses
local PANEL = {}

function PANEL:Init()
    self:Dock(FILL)
    self:DockPadding(S(20), S(46), S(20), S(16))

    ix.gui.health = self
end

function PANEL:Rebuild()
    self:Clear()
    BuildHealthStatusView(self, LocalHealthStatuses, LocalPlayer())
end

function PANEL:Paint(w, h)
    PaintHealthStatusFrame(w, h, "kahsDiagnostics")
end

function PANEL:PaintOver(w, h)
    PaintHealthStatusScanlines(w, h)
end

vgui.Register("ixHealthStatusView", PANEL, "EditablePanel")

hook.Add("CreateMenuButtons", "ixHealthStatusView", function(tabs)
    if not ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

    tabs["health"] = {
        Create = function(info, container)
            container:Add("ixHealthStatusView")
        end,
        -- also runs right after Create, medicine could have been picked up or used since the last time
        OnSelected = function(info, container)
            if IsValid(ix.gui.health) then
                ix.gui.health:Rebuild()
            end
        end
    }
end)

-- if the tab menu is open on the health tab right now
function KAHS_IsHealthTabOpen()
    local menu = ix.gui.menu

    return IsValid(menu) and not menu.bClosing and IsValid(ix.gui.health) and menu:GetActiveTab() == "health"
end

function KAHS_SetLocalStatuses(healthStatuses)
    LocalHealthStatuses = healthStatuses or {}

    if KAHS_IsHealthTabOpen() then
        ix.gui.health:Rebuild()
    end

    if HealthStatusFrame and IsValid(HealthStatusFrame) and HealthStatusFrame.isSelf then
        OpenHealthStatusView(LocalHealthStatuses, LocalPlayer(), true)
    end
end

-- by status, the server sends new tables whenever something about them changes
local hudLabels = setmetatable({}, {__mode = "k"})
local hudLabelScale

-- the text next to an icon and how wide it is, only made again when the time left changes
local function GetHudLabel(v)
    local seconds = v.stopsIn and IsIdentified(v) and math.max(0, math.Round(v.stopsIn - CurTime())) or nil
    local language = ix.option.Get("language", "english")
    local scale = S(100)

    if hudLabelScale != scale then
        hudLabelScale = scale
        hudLabels = setmetatable({}, {__mode = "k"})
    end

    local cached = hudLabels[v]

    if cached and cached.seconds == seconds and cached.language == language then
        return cached.text, cached.width
    end

    local text = string.upper(L((KAHS_GetStatusDisplay(v))))

    if seconds then
        text = text .. " " .. string.FormattedTime(seconds, "%02i:%02i")
    end

    if v.level and IsIdentified(v) then
        text = text .. " " .. GetLevelText(v)
    end

    surface.SetFont("HealthStatusScaled3")
    local width = surface.GetTextSize(text) + S(16)

    hudLabels[v] = {text = text, width = width, seconds = seconds, language = language}

    return text, width
end

-- status icons on the right side of the screen
hook.Add("HUDPaint", "kahs_status_hud", function()
    local client = LocalPlayer()
    if not client:Alive() or not client:GetCharacter() then return end

    local x = ScrW() - S(64)
    local y = ScrH() * 0.3

    for k,v in pairs(LocalHealthStatuses) do
        local status = SH_KAHS_HEALTH_STATUSES[v.name]

        -- progressive ones only show up here once they matter
        if status and IsHealthStatusActive(v) and (v.level or 100) >= 5 then
            local icon, color = GetHealthStatusIcon(v)

            DrawHealthStatusBox(x, y, S(48), S(48), bgFrameColor, color)
            DrawHealthStatusIcon(icon, x + S(9), y + S(9), S(30), color)

            -- small badges so you still see what kind of wound it is
            if v.bleeding and icon != "bleeding" then
                DrawHealthStatusIcon("bleeding", x + S(32), y + S(30), S(16), bleedingColor)
            end

            if v.infected and icon != "infected" and IsIdentified(v) then
                DrawHealthStatusIcon("infected", x + S(32), y + S(2), S(16), infectedColor)
            end

            local label, width = GetHudLabel(v)

            DrawHealthStatusBox(x - width - S(4), y + S(12), width, S(24), bgFrameColor, color)
            draw.SimpleText(label, "HealthStatusScaled3", x - S(12), y + S(24), whiteColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            y = y + S(56)
        end
    end
end)
