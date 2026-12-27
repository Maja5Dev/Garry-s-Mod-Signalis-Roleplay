
-- Shared by everything the supply department uses. It builds on the electrical department's entities, which already save,
-- wire up and open them.

ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Supply Base"
ENT.Category = "Signalis Supply"
ENT.Spawnable = false
ENT.AdminOnly = true

ENT.refusePhrase = "supplyNotWorker"

function ENT:CanOperate(client)
	return ix.plugin.Get("supply_department"):IsWorker(client)
end
