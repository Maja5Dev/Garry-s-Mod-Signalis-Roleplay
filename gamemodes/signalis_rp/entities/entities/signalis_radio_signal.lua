
AddCSLuaFile()

-- The broadcast behind the "signal_generator" item, which spawns and configures it. It isn't in the spawn menu
-- anymore, but ones that are already placed or persisted on a map still work as standalone props.

ENT.Type      = "anim"
ENT.Base      = "base_anim"
ENT.PrintName = "Radio Signal"
ENT.Category  = "Helix"
ENT.Spawnable = false
ENT.bNoPersist = true
ENT.Editable  = true

function ENT:SetupDataTables()
    self:NetworkVar("Int", "Frequency", { KeyName = "frequency", Edit = { type = "Int", min = 0, max = 300000, order = 1 } })
    self:NetworkVar("String", "Sound", { KeyName = "snd", Edit = { type = "Generic", order = 2 } })
    self:NetworkVar("Float", "Length", { KeyName = "length", Edit = { type = "Float", min = 0, max = 1000, order = 3 } })
    self:NetworkVar("Bool", "Burst", { KeyName = "is_burst", Edit = { type = "Boolean", order = 4 } })
    self:NetworkVar("Float", "Strength", { KeyName = "strength", Edit = { type = "Float", min = 0, max = 1, order = 5 } })
    self:NetworkVar("Float", "MaxDistance", { KeyName = "posmaxdistance", Edit = { type = "Float", min = 0, max = 50000, order = 6 } })
    self:NetworkVar("String", "Transcription", { KeyName = "transcription", Edit = { type = "Generic", title = "Transcription", order = 7 } })

    if SERVER then
        self:SetFrequency(84000)
        self:SetSound("sound/eternalis/signalis_radio/tcp_d1_12_three_note_odditiy_irdial.mp3")
        self:SetLength(245)
        self:SetBurst(true)
        self:SetStrength(0.7)
        self:SetMaxDistance(10000)
    end
end

if SERVER then
    function ENT:Initialize()
        self:SetModel("models/props_lab/reciever01a.mdl")

        -- Attached to an item, which already has the model and physics
        if self.bAttached then
            self.DoNotDuplicate = true
            self:SetMoveType(MOVETYPE_NONE)
            self:SetSolid(SOLID_NONE)
            self:DrawShadow(false)
            return
        end

        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)

        local phys = self:GetPhysicsObject()
        if IsValid(phys) then phys:Wake() end
    end

    -- important for all CLIENTs to have the entity
    function ENT:UpdateTransmitState()
        return TRANSMIT_ALWAYS
    end
else
    function ENT:Draw()
        if IsValid(self:GetParent()) then return end

        self:DrawModel()
    end

    -- Without this, radios would keep playing the recording after the signal is gone
    function ENT:OnRemove()
        local s = self.Signal
        if not s then return end

        s.removed = true
        if IsValid(s.sound) then s.sound:Stop() end
        self.Signal = nil
    end
end

function ENT:GetSignal()
    local s = self.Signal or {}
    self.Signal = s

    s.frequency      = self:GetFrequency()
    s.snd            = self:GetSound()
    s.length         = self:GetLength()
    s.is_burst       = self:GetBurst()
    s.strength       = self:GetStrength()
    s.pos            = self:GetPos()
    s.posMaxDistance = self:GetMaxDistance()
    s.transcription  = self:GetTranscription()

    return s
end
