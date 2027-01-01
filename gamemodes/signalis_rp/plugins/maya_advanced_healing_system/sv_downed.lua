
-- going down instead of dying, see the Downed configs in sh_plugin.lua

util.AddNetworkString("kahs_downed_choice")

local plymeta = FindMetaTable("Player")

-- health they get back up with
local KAHS_REVIVE_HEALTH = 25
-- nobody can be finished off right after going down, or the rest of a shotgun blast would do it
local KAHS_DOWNED_GRACE = 3

function KAHS_IsDownedEnabled()
    return ix.config.Get("AdvancedHealingSystemEnabled", true) and ix.config.Get("AdvancedHealingSystemDowned", false)
end

local function clearDowned(ply)
    ply.kahsDowned = nil
    ply.kahsDownedUntil = nil
    ply.kahsDownedGrace = nil
    ply.kahsDownedChoice = nil
    ply.kahsIgnoreUntil = nil

    ply:SetNetVar("kahsDowned", nil)
    ply:SetLocalVar("kahsDownedUntil", nil)
end

-- immune to health statuses, dying and being downed, given by staff
function plymeta:KAHS_IsImmune()
    return self.kahsImmuneUntil != nil and self.kahsImmuneUntil > CurTime()
end

-- whether nothing can kill or down them right now, either immune or they chose to ignore being downed
function plymeta:KAHS_CantGoDown()
    if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return false end

    return self:KAHS_IsImmune() or (self.kahsIgnoreUntil != nil and self.kahsIgnoreUntil > CurTime())
end

-- time in seconds, 0 takes it away, also clears what they already have
function plymeta:KAHS_SetImmunity(time, clarstatuses)
    if time <= 0 then
        self.kahsImmuneUntil = nil
        return
    end

    self.kahsImmuneUntil = CurTime() + time

    if clarstatuses then
        self:RemoveAllHealthStatuses()
    end

    self:KAHS_Revive()
end

-- puts them on the floor without a way to get up on their own
local function layDown(ply)
    if !IsValid(ply) or !ply.kahsDowned or !ply:Alive() then return end

    if ply:InVehicle() then
        ply:ExitVehicle()
    end

    local ragdoll = ply.ixRagdoll

    if IsValid(ragdoll) then
        -- already lying there (asleep or stunned), keep that ragdoll but stop it from waking them up
        ragdoll.ixGrace = math.huge
        ply:SetAction(false)

        timer.Create("ixUnRagdoll" .. ply:SteamID(), 0.33, 0, function()
            if IsValid(ply) and IsValid(ragdoll) and ply.ixRagdoll == ragdoll then
                ply:SetPos(ragdoll:GetPos())
            else
                timer.Remove("ixUnRagdoll" .. ply:SteamID())
            end
        end)
    else
        -- the endless grace time is what blocks /CharGetUp
        ply:SetRagdolled(true, nil, math.huge)
        ragdoll = ply.ixRagdoll
    end

    -- clients find out whose body it is with this
    ply:SetNetVar("kahsDowned", ragdoll:EntIndex())
end

-- time is how long they stay down, the DownedTime config if not set, 0 means until someone helps
function plymeta:KAHS_Down(time)
    if self.kahsDowned then return end

    -- a set time means they were already down before reconnecting, they had their choice
    self.kahsDownedChoice = !time and ix.config.Get("AdvancedHealingSystemDownedChoice", true) or nil

    time = time or ix.config.Get("AdvancedHealingSystemDownedTime", 300)

    self.kahsDowned = true
    self.kahsDownedGrace = CurTime() + KAHS_DOWNED_GRACE
    self.kahsDownedUntil = time > 0 and CurTime() + time or nil
    self:SetLocalVar("kahsDownedUntil", self.kahsDownedUntil)

    -- not safe to make a ragdoll in the middle of a damage event
    timer.Simple(0, function()
        layDown(self)

        if IsValid(self) and self.kahsDownedChoice then
            net.Start("kahs_downed_choice")
            net.Send(self)
        end
    end)
end

-- they stay down until they answer, and only get to answer once
net.Receive("kahs_downed_choice", function(len, ply)
    local choice = net.ReadUInt(2)

    if !ply.kahsDownedChoice or !ply.kahsDowned or !ply:Alive() then return end
    if choice == KAHS_DOWNED_PK and !ix.config.Get("AdvancedHealingSystemDownedPK", true) then return end
    ply.kahsDownedChoice = nil

    if choice == KAHS_DOWNED_DIE then
        ix.log.Add(ply, "kahs", ply:Nick() .. " chose to die instead of staying downed")
        ply:Kill()
    elseif choice == KAHS_DOWNED_PK then
        local character = ply:GetCharacter()

        ix.log.Add(ply, "kahs", ply:Nick() .. " chose to die permanently, their character is locked")

        -- same as /CharBan, so /CharUnban unlocks it
        character:SetData("banned", true)
        ply:Kill()
        -- saved right away, it's not their character anymore after the respawn so leaving wouldn't save it
        character:Save()
    elseif choice == KAHS_DOWNED_IGNORE then
        local time = ix.config.Get("AdvancedHealingSystemDownedIgnoreTime", 180)
        if time <= 0 then return end

        ply:KAHS_Revive()
        ply.kahsIgnoreUntil = CurTime() + time

        ply:NotifyLocalized("kahsDownedIgnored", math.Round(time / 60, 1))
        ix.log.Add(ply, "kahs", ply:Nick() .. " chose to ignore being downed")
    end
end)

function plymeta:KAHS_Revive()
    if !self.kahsDowned then return end

    clearDowned(self)

    self:SetHealth(math.max(self:Health(), math.min(KAHS_REVIVE_HEALTH, self:GetMaxHealth())))
    self:SetRagdolled(false)
end

-- for things that kill without damage, returns true if they shouldn't die from it
function plymeta:KAHS_DownInsteadOfKill()
    if self:KAHS_CantGoDown() then return true end
    if !KAHS_IsDownedEnabled() then return false end

    self:KAHS_Down()
    return true
end

-- the last hook before the health gets taken, so anything that blocks or scales damage already ran
hook.Add("HandlePlayerArmorReduction", "KAHS_DownedDamage", function(ply, dmginfo)
    local cantGoDown = ply:KAHS_CantGoDown()

    if (!KAHS_IsDownedEnabled() and !cantGoDown) or !ply:GetCharacter() then
        -- armor doesn't help against bleeding out
        if ply.kahsStatusDamage then return true end

        return
    end

    -- armor first, it could be what saves them
    if !ply.kahsStatusDamage then
        GAMEMODE:HandlePlayerArmorReduction(ply, dmginfo)
    end

    if dmginfo:GetDamage() < ply:Health() then return true end

    -- being dragged around shouldn't finish them off
    if ply.kahsDowned and ix.config.Get("AdvancedHealingSystemDownedFinish", false)
    and ply.kahsDownedGrace < CurTime() and !dmginfo:IsDamageType(DMG_CRUSH) then
        return true
    end

    -- hunger can take the last health point before it does damage
    if ply:Health() < 1 then
        ply:SetHealth(1)
    end

    dmginfo:SetDamage(ply:Health() - 1)

    if !ply.kahsDowned and !cantGoDown then
        local attacker = dmginfo:GetAttacker()
        local name = "something"

        if IsValid(attacker) then
            name = attacker:IsPlayer() and attacker:Nick() or attacker:GetClass()
        end

        ply:KAHS_Down()
        ix.log.Add(ply, "kahs", ply:Nick() .. " was downed by " .. name)
    end

    return true
end)

timer.Create("KAHS_DownedThink", 0.5, 0, function()
    for _, v in ipairs(player.GetAll()) do
        if v.kahsImmuneUntil and v.kahsImmuneUntil < CurTime() then
            v.kahsImmuneUntil = nil
            v:NotifyLocalized("kahsImmunityEnded")
        end

        if v.kahsIgnoreUntil and v.kahsIgnoreUntil < CurTime() then
            v.kahsIgnoreUntil = nil
            v:NotifyLocalized("kahsDownedIgnoreEnded")
        end

        if !v.kahsDowned or !v:Alive() then continue end

        if !KAHS_IsDownedEnabled() then
            v:KAHS_Revive()
        elseif v.kahsDownedUntil and v.kahsDownedUntil < CurTime() then
            if ix.config.Get("AdvancedHealingSystemDownedDeath", false) then
                ix.log.Add(v, "kahs", v:Nick() .. " died from their injuries")
                v:Kill()
            else
                v:KAHS_Revive()
                v:NotifyLocalized("kahsDownedWokeUp")
            end
        elseif !IsValid(v.ixRagdoll) or v.ixRagdoll:EntIndex() != v:GetNetVar("kahsDowned") then
            -- the ragdoll got removed or replaced, by a map cleanup or a stun for example
            layDown(v)
        end
    end
end)

hook.Add("PlayerDeath", "KAHS_DownedDeath", clearDowned)
hook.Add("PlayerSpawn", "KAHS_DownedSpawn", function(ply)
    clearDowned(ply)

    -- died permanently, back to the character menu instead of respawning
    local character = ply:GetCharacter()

    if character and character:GetData("banned") == true then
        character:Kick()
    end
end)

-- no switching characters or reconnecting to get out of it
hook.Add("CanPlayerUseCharacter", "KAHS_DownedUseCharacter", function(ply)
    if ply.kahsDowned and ply:Alive() and ply:GetCharacter() then
        return false, "@kahsDownedNoSwitch"
    end
end)

hook.Add("CharacterPreSave", "KAHS_DownedPreSave", function(character)
    local client = character:GetPlayer()
    if !IsValid(client) or client:GetCharacter() != character then return end

    local remaining

    if client.kahsDowned and client:Alive() then
        remaining = client.kahsDownedUntil and math.max(1, math.Round(client.kahsDownedUntil - CurTime())) or 0
    end

    character:SetData("kahsDowned", remaining, true)
end)

hook.Add("PlayerLoadedCharacter", "KAHS_DownedLoadedCharacter", function(ply, character)
    -- it was given to the character they had before
    ply.kahsImmuneUntil = nil

    local remaining = character:GetData("kahsDowned")

    if remaining and KAHS_IsDownedEnabled() then
        ply:KAHS_Down(remaining)
    end
end)
