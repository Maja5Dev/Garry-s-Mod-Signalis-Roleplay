
-- An invisible point that players look through while they watch a security camera. It has to be networked everywhere, or
-- the client can't look through it from the other side of the map.

ENT.Type = "anim"
ENT.PrintName = "Security Camera View"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.DisableDuplicator = true
ENT.bNoPersist = true

if (SERVER) then
	function ENT:Initialize()
		self:SetModel("models/hunter/blocks/cube025x025x025.mdl")
		self:SetSolid(SOLID_NONE)
		self:SetMoveType(MOVETYPE_NONE)
		self:DrawShadow(false)
	end

	function ENT:UpdateTransmitState()
		return TRANSMIT_ALWAYS
	end
else
	function ENT:Draw()
	end
end
