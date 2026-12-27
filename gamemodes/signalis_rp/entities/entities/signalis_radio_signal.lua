
AddCSLuaFile()

ENT.Type      = "anim"
ENT.Base      = "base_anim"
ENT.PrintName = "Radio Signal"
ENT.Category  = "Helix"
ENT.Spawnable = true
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
    function ENT:SpawnFunction(ply, tr, className)
        if not tr.Hit then return end

        local ent = ents.Create(className)
        ent:SetPos(tr.HitPos + tr.HitNormal * 10)
        ent:Spawn()
        ent:Activate()
        return ent
    end

    function ENT:Initialize()
        self:SetModel("models/props_lab/reciever01a.mdl")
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
