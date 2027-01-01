
ENT.Type = "anim"
ENT.Base = "ix_gas_tank"
ENT.PrintName = "Gas Storage Tank"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.bMovable = false
ENT.phrase = "powerGasStorage"
ENT.modelConfig = "electricalGasStorageModel"
ENT.capacity = 10
ENT.toughness = 5

function ENT:CanPickUp()
	return false
end
