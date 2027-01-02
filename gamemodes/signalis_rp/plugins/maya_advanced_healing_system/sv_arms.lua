-- A broken arm can't hold on to things, and not hold two-handed weapons at all (status.no_two_handed).
-- What counts as two-handed is in KAHS_IsTwoHanded in sh_plugin.lua
-- Hard hits can also knock the weapon out of their hands, without breaking anything

local plymeta = FindMetaTable("Player")

local function notifyArm(ply)
    -- scrolling through the weapons would spam it
    if (ply.kahsNextArmNotify or 0) > CurTime() then return end
    ply.kahsNextArmNotify = CurTime() + 3

    ply:NotifyLocalized("kahsArmTwoHanded")
end

-- makes them drop the weapon, or put it away if it has a phrase for that
local function loseWeapon(ply, weapon, dropChance, dropPhrase, putAwayPhrase)
    -- not in the middle of the hit
    timer.Simple(0, function()
        -- ragdolling already took their weapons
        if !IsValid(ply) or !ply:Alive() or IsValid(ply.ixRagdoll) or !IsValid(weapon) then return end

        -- hands, keys and the like aren't items
        local item = weapon.ixItem
        if !item or item:GetData("equip") != true then return end

        local canDrop = !item.noDrop and hook.Run("CanPlayerDropItem", ply, item) != false
        if !canDrop and !putAwayPhrase then return end

        local drop = canDrop and math.Rand(0, 100) < dropChance

        item:Unequip(ply, false)

        -- out of its equipment slot, it falls down too if there's no space
        if !drop and ix.equipment.GetSlot(item) and !ix.equipment.MoveToInventory(ply, item) then
            drop = canDrop
        end

        if drop and item:Transfer(nil, nil, nil, ply) then
            ply:EmitSound("physics/metal/weapon_impact_hard" .. math.random(1, 3) .. ".wav", 70)
            ply:NotifyLocalized(dropPhrase, item:GetName())
        elseif putAwayPhrase then
            ply:NotifyLocalized(putAwayPhrase, item:GetName())
        end

        ply:SelectWeapon("ix_hands")
    end)
end

-- called when they get the status
function plymeta:KAHS_LoseGrip()
    local weapon = self:GetActiveWeapon()

    if IsValid(weapon) and math.Rand(0, 100) < ix.config.Get("AdvancedHealingSystemBrokenArmLoseWeapon", 80) then
        loseWeapon(self, weapon, ix.config.Get("AdvancedHealingSystemBrokenArmDropWeapon", 60), "kahsArmDropped", "kahsArmPutAway")
    end
end

-- not falls, fire, poison and the like, nothing hits them there
local KNOCK_DAMAGE = bit.bor(DMG_CLUB, DMG_SLASH, DMG_CRUSH, DMG_VEHICLE, DMG_BLAST, DMG_SHOCK, DMG_SONIC)
local BULLET_DAMAGE = bit.bor(DMG_BULLET, DMG_BUCKSHOT, DMG_SNIPER)

-- this is after armor, so good armor helps to hold on
hook.Add("PostEntityTakeDamage", "KAHS_KnockWeapon", function(ply, dmginfo, took)
    if !took or !ply:IsPlayer() or !ply:Alive() or ply.kahsStatusDamage or ply:KAHS_IsImmune() then return end
    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

    local needed = ix.config.Get("AdvancedHealingSystemKnockDamage", 20)

    if dmginfo:IsDamageType(BULLET_DAMAGE) then
        -- they go through more than they push, or every firefight would end with the guns on the floor
        needed = needed * 2
    elseif !dmginfo:IsDamageType(KNOCK_DAMAGE) then
        return
    end

    local damage = dmginfo:GetDamage()
    local weapon = ply:GetActiveWeapon()
    if damage < needed or !IsValid(weapon) then return end

    -- twice the damage is twice as likely
    if math.Rand(0, 100) < ix.config.Get("AdvancedHealingSystemKnockChance", 25) * damage / needed then
        loseWeapon(ply, weapon, 100, "kahsHitDropped")
    end
end)

-- for weapons that were already out, or came back after getting up
function plymeta:KAHS_CheckTwoHanded()
    if KAHS_CantHold(self, self:GetActiveWeapon()) then
        self:SelectWeapon("ix_hands")
        notifyArm(self)
    end
end

-- every way to equip something asks this first
hook.Add("CanPlayerInteractItem", "KAHS_CanPlayerInteractItem", function(client, action, item)
    if action != "Equip" or !KAHS_HasWeakArm(client) then return end

    if isnumber(item) then
        item = ix.item.instances[item]
    end

    if istable(item) and KAHS_IsTwoHandedItem(item) then
        notifyArm(client)
        return false
    end
end)

hook.Add("PlayerSwitchWeapon", "KAHS_NotifyTwoHanded", function(ply, oldWeapon, newWeapon)
    if KAHS_CantHold(ply, newWeapon) then
        notifyArm(ply)
        return true
    end
end)
