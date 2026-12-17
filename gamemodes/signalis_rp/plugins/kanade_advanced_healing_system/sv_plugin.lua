
util.AddNetworkString("kahs_viewHealthMenu")
util.AddNetworkString("kahs_heal")
util.AddNetworkString("kahs_add_status")
util.AddNetworkString("kahs_remove_status")
 
local plymeta = FindMetaTable("Player")

ix.log.AddType("kahs", function(client, logText)
    return logText
end, FLAG_NORMAL)

net.Receive("kahs_remove_status", function(len, ply)
    local statusName = net.ReadString()
    local target = net.ReadEntity()

    if ix.config.Get("AdvancedHealingSystemEnabled", true) and (ply:IsStaff() or ix.config.Get("AdvancedHealingSystemPlayersControl", false)) then
        if !ply:IsStaff() then
            if isnumber(ply.kahsActionDelay) and ply.kahsActionDelay > CurTime() then
                ply:Notify("Action delay!")
                return
            end

            ply.kahsActionDelay = CurTime() + 2
        end

        local status = SH_KAHS_HEALTH_STATUSES[statusName]

        if status then
            ply:RemoveHealthStatus(statusName)
            ply:Notify("Removed status " .. statusName)
            if ply != target then
                target:Notify("Removed status " .. statusName)
            end

            ix.log.Add(ply, "kahs", ply:Nick() .. " removed status " .. statusName .. " from " .. target:Nick())

            net.Start("kahs_viewHealthMenu")
                net.WriteTable(ply:GetHealthStatus())
                net.WriteEntity(target)
            net.Send(ply)
        else
            error("health status " .. statusName .. " not found for player " .. ply:Nick())
        end
    else
        ply:NotifyLocalized("cmdHealthStatusError")
    end
end)

net.Receive("kahs_add_status", function(len, ply)
    local statusName = net.ReadString()
    local target = net.ReadEntity()

    if ix.config.Get("AdvancedHealingSystemEnabled", true) and (ply:IsStaff() or ix.config.Get("AdvancedHealingSystemPlayersControl", false)) then
        if !ply:IsStaff() then
            if isnumber(ply.kahsActionDelay) and ply.kahsActionDelay > CurTime() then
                ply:Notify("Action delay!")
                return
            end

            ply.kahsActionDelay = CurTime() + 2
        end

        local status = SH_KAHS_HEALTH_STATUSES[statusName]

        if status then
            target:GiveHealthStatus(statusName)
            ply:Notify("Added status " .. statusName)
            if ply != target then
                target:Notify("Added status " .. statusName)
            end

            ix.log.Add(ply, "kahs", ply:Nick() .. " added status " .. statusName .. " to " .. target:Nick())

            net.Start("kahs_viewHealthMenu")
                net.WriteTable(ply:GetHealthStatus())
            net.Send(ply)
        else
            error("health status " .. statusName .. " not found for player " .. ply:Nick())
        end
    else
        ply:NotifyLocalized("cmdHealthStatusError")
    end
end)

local function worsenCheck(ply, worsens)
    for k3,v3 in pairs(worsens) do
        local statuses = ply:GetHealthStatus()

        local found_status = false
        for k4,v4 in pairs(statuses) do
            if v4.name == v3 then
                print(v.name .. " worsens " .. v3)
                found_status = true

                -- If they already have the status it worsens, prolong it by 20%
                if v4.stopsIn then
                    v4.stopsIn = v4.stopsIn * 1.2
                end

                if v4.worsened_already == nil then
                    v4.worsened_already = true
                end

                if v4.develops_into and v4.worsened_already == true then
                    print(v.name .. " developed into " .. v4.develops_into)
                    ply:GiveHealthStatus(v4.develops_into)
                end
            end
        end

        -- worsen status not found, give it
        if !found_status then
            ply:GiveHealthStatus(v3)
        end
    end
end

function plymeta:KAHS_UseHealingItem(activator, item_name, medication_parentclass)
    local statuses = self:GetHealthStatus()

    for k3,v3 in pairs(statuses) do
        local statusTab = SH_KAHS_HEALTH_STATUSES[v3.name]

        -- heals completely
        if statusTab.healed_by and table.HasValue(statusTab.healed_by, medication_parentclass) then
            print(medication_parentclass .. " heals " .. v3.name)

            if self:IsReplika() and isfunction(statusTab.replika_on_use) then
                local effect = statusTab.replika_on_use(self, v3.name, item_name)

                if effect == 1 then
                    return
                elseif effect == 2 then
                    self:RemoveHealthStatus(v3.name)
                    return
                end
            end

            if !self:IsReplika() and isfunction(statusTab.gestalt_on_use) then
                statusTab.gestalt_on_use(self, v3.name, item_name)
            end

            if self:IsReplika() and statusTab.replika_can_use != true then
                activator:ChatPrint("Replika cannot use this item")
            end

            if !self:IsReplika() and statusTab.replika_only then
                activator:ChatPrint("Only Replikas can use this")
            end

            self:RemoveHealthStatus(v3.name)
            activator:ChatPrint("Healed " .. v3.name)

            if SH_KAHS_MEDICAMENTS[medication_parentclass].worsens then
                worsenCheck(self, v.worsens, statuses)
            end

            --PrintTable(inventory:GetItemsByUniqueID(item_name, false))
            --print(inventory:GetItemsByUniqueID(item_name, false)[1].id)

            inventory:Remove(inventory:GetItemsByUniqueID(item_name, false)[1].id)

            -- finished
            net.Start("kahs_heal")
            net.Send(self)

            return

        -- only reduces
        elseif statusTab.reduced_by and table.HasValue(statusTab.reduced_by, medication_parentclass) then
            print(medication_parentclass .. " reduces " .. v3.name)

            if v3.stopsIn then
                v3.stopsIn = math.Clamp(v3.stopsIn * 0.7, v3.stopsIn - 60, v3.stopsIn)

                if v3.stopsIn < CurTime() then
                    self:RemoveHealthStatus(v3.name)
                end
            end

            if SH_KAHS_MEDICAMENTS[medication_parentclass].worsens then
                worsenCheck(self, v.worsens, statuses)
            end

            inventory:Remove(inventory:GetItemsByUniqueID(item_name, false)[1].id)

            -- finished
            net.Start("kahs_heal")
            net.Send(self)

            return
        end
    end
end

net.Receive("kahs_heal", function(len, ply)
    local medication = net.ReadString()
    local target = net.ReadEntity()

    --print("trying medication " .. medication .. " on " .. tostring(target))

    local tr = ply:GetEyeTrace()
--tr.Entity = Entity(1) --  DEBUUUUUUUUUUUUUUUUUUUUUG TODO DELETE

    if tr.Entity then
        local character = ply:GetCharacter()

        if character then
            local inventory = character:GetInventory()

            if inventory then
                for medication_parentclass,v in pairs(SH_KAHS_MEDICAMENTS) do
                    if v.items then
                        -- go thru all the items that could be the specified medication
                        for k2, item_name in pairs(v.items) do
                            if medication == item_name and inventory:HasItem(item_name) then
                                print("medicine found " .. item_name)

                                target:KAHS_UseHealingItem(ply, item_name, medication_parentclass)

                                -- finished
                                --net.Start("kahs_heal")
                                --net.Send(ply)
                                return
                            end
                        end
                    end
                end
                print("medicaments not found")
            else
                error("inventory not found for player " .. ply:Nick())
            end

        else
            error("character not found for player " .. ply:Nick())
        end
    else
        ErrorNoHalt("KAHS - 2 Entity error " .. tostring(ent) .. " - " .. tostring(tr.Entity))
    end
end)

net.Receive("kahs_viewHealthMenu", function(len, ply)
    local ent = net.ReadEntity()

    local tr = ply:GetEyeTrace()
--tr.Entity = ply --  DEBUUUUUUUUUUUUUUUUUUUUUG TODO DELETE

    if tr.Entity == ent then
        net.Start("kahs_viewHealthMenu")
            net.WriteTable(ply:GetHealthStatus())
        net.Send(ply)
    else
        ErrorNoHalt("KAHS Entity error " .. tostring(ent) .. " - " .. tostring(tr.Entity))
    end
end)

-- lua_run Entity(1):GiveHealthStatus("bruises", 100)

function plymeta:GiveHealthStatus(statusName, time, bleeding, infected)
    self.healthStatuses = self.healthStatuses or {}

    local status = SH_KAHS_HEALTH_STATUSES[statusName]

    if not status then
        error("KAHS HEALTH STATUS " .. tostring(statusName) .. " NOT FOUND")
    end

    local statusTab = {
        name = statusName,
        nextDecay = 1,
        bleeding = false,
        infected = false,
    }

    if bleeding then
        statusTab.bleeding = bleeding
    end

    if infected then
        statusTab.infected = infected
    end

    if time then
        statusTab.stopsIn = CurTime() + time

    elseif (status.reduced_by and table.HasValue(status.reduced_by , "time")) or (status.healed_by and table.HasValue(status.healed_by , "time")) then
        statusTab.stopsIn = CurTime() + (status.natural_heal_time * math.Rand(0.8, 1.2))
    end

    table.ForceInsert(self.healthStatuses, statusTab)
end

function plymeta:GetHealthStatus()
    return self.healthStatuses or {}
end

function plymeta:RemoveHealthStatus(statusName)
    for k,v in pairs(self.healthStatuses) do
        if v.name == statusName then
            table.RemoveByValue(self.healthStatuses, v)
            return
        end
    end
end

function plymeta:RemoveAllHealthStatuses()
    self.healthStatuses = {}
end

hook.Add("ScalePlayerDamage", "KAHS_ScalePlayerDamage", function(ply, hitgroup, dmginfo)
    local get_internal_wounds = false
    local get_organ_damage = false
    local get_bruises = false
    local get_lacerations = false

    if dmginfo:GetDamage() > 2 then
        ply:GiveHealthStatus("shock")
    end

    ply:GiveHealthStatus("pain")

    -- fall
    if dmginfo:IsDamageType(DMG_FALL) then
        if math.random(1, 11) < 6 then
            get_bruises = true
        end

        if math.random(1, 10) < 3 then
            get_lacerations = true
        end

        if dmginfo:GetDamage() > 20 and math.random(1, 10) < 4 then
            ply:GiveHealthStatus("broken_limb")
        end
    end

    -- slash
    if dmginfo:IsDamageType(DMG_SLASH) then
        ply:GiveHealthStatus("slash_wounds")

        if math.random(1, 11) < 3 then
            get_bruises = true
        end

        if math.random(1, 10) < 6 then
            get_lacerations = true
        end
    end

    -- blunt damage
    if dmginfo:IsDamageType(DMG_CLUB) or dmginfo:IsDamageType(DMG_BLAST) or dmginfo:IsDamageType(DMG_CRUSH) then
        get_bruises = true

        if math.random(1, 11) < 3 then
            get_organ_damage = true
        end

        if math.random(1, 10) < 5 then
            get_internal_wounds = true
        end

        if math.random(1, 10) < 4 then
            get_lacerations = true
        end
    end

    -- gun damage
    if dmginfo:IsDamageType(DMG_BULLET) or dmginfo:IsDamageType(DMG_BUCKSHOT) or dmginfo:IsDamageType(DMG_SNIPER) then
        ply:GiveHealthStatus("gunshot_wounds")

        if math.random(1, 10) < 5 then
            get_organ_damage = true
        end

        if math.random(1, 10) < 6 then
            get_internal_wounds = true
        end

        if math.random(1, 10) < 5 then
            get_lacerations = true
        end

        if math.random(1, 10) < 3 then
            ply:GiveHealthStatus("retained_bullet")
        end
    end

    -- burn damage
    if dmginfo:IsDamageType(DMG_ACID) or dmginfo:IsDamageType(DMG_SLOWBURN) or dmginfo:IsDamageType(DMG_PLASMA) or dmginfo:IsDamageType(DMG_BURN) then
        ply:GiveHealthStatus("burn", math.random(100,300))
    end

    -- radiation
    if dmginfo:IsDamageType(DMG_RADIATION) then
        ply:GiveHealthStatus("radiation", math.random(50,200))
    end
    -- nervegas / paralysis
    if dmginfo:IsDamageType(DMG_NERVEGAS) or dmginfo:IsDamageType(DMG_POISON) then
        ply:GiveHealthStatus("nerve_damage", math.random(10,30))
    end
    if dmginfo:IsDamageType(DMG_PARALYZE) then
        ply:GiveHealthStatus("paralysis", math.random(10,30))
    end
    --drown
    if dmginfo:IsDamageType(DMG_DROWN) then
        ply:GiveHealthStatus("oxygen_low", 10)
    end

    -- apply effects
    if get_internal_damage then
        ply:GiveHealthStatus("internal_wounds")
    end
    if get_organ_damage then
        ply:GiveHealthStatus("organ_damage")
    end
    if get_bruises then
        ply:GiveHealthStatus("bruises")
    end
    if get_lacerations then
        ply:GiveHealthStatus("lacerations")
    end
end)

local next_health_check = 0
hook.Add("Tick", "KAHS_Tick", function(ply, hitgroup, dmginfo)
    if next_health_check > CurTime() then return end
    if ix.config.Get("AdvancedHealingSystemEnabled", true) == false then return end

    for k,v in pairs(player.GetAll()) do
        for _, hStatus in pairs(v:GetHealthStatus()) do
            local stat = SH_KAHS_HEALTH_STATUSES[hStatus.name]

            if stat.stopsIn and stat.stopsIn < CurTime() then
                ply:RemoveHealthStatus(hStatus.name)
                continue
            end

            if stat.bleeds and hStatus.bleeding == false and math.random(1,10) < 2 then
                ply:GiveHealthStatus("bloodloss", math.random(10,20))
            end

            if stat.can_get_infected and hStatus.infected == false and math.random(1,10) < 2 then
                ply:GiveHealthStatus("infection", math.random(10,20))
            end

            if stat.health_drop_by and hStatus.nextDecay < CurTime() and ix.config.Get("AdvancedHealingSystemLethal", true) == false then
                if v:Health() - stat.health_drop_by < 1 and stat.can_kill then
                    local dmg = DamageInfo()
                    dmg:SetDamage(10)
                    dmg:SetAttacker(v)
                    dmg:SetInflictor(v)
                    dmg:SetDamageType(stat.dmg_type)
                    v:TakeDamageInfo(dmg)
                end

                v:SetHealth(math.Clamp(v:Health() - stat.health_drop_by, 6, v:GetMaxHealth()))
                hStatus.nextDecay = CurTime() + (stat.health_drop_delay * ix.config.Get("AdvancedHealingSystemDamageSpeed", 1))
            end
        end
    end

    next_health_check = CurTime() + 0.1
end)
