
ENT.Type = "anim"
ENT.Base = "ix_supply_base"
ENT.PrintName = "Request Terminal"
ENT.Category = "Signalis Supply"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "machine"
ENT.powerDemand = 5
ENT.phrase = "supplyRequestTerminal"
ENT.modelConfig = "supplyRequestModel"
ENT.refusePhrase = "supplyNotEmployed"

function ENT:CanOperate(client, action)
	local plugin = ix.plugin.Get("supply_department")

	if (action == nil or action == "request") then
		return plugin:CanRequest(client)
	end

	return plugin:IsWorker(client)
end

if (CLIENT) then
	function ENT:GetStatus()
		return L(self:GetNetVar("powered", true) and "powerOn" or "powerOff")
	end
end
