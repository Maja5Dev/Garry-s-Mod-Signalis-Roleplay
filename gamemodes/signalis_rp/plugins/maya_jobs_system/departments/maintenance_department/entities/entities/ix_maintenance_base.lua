
-- Shared by the machines of the maintenance department. They build on the electrical department's entities, which already
-- save, wire up and open them.

ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Maintenance Base"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = false
ENT.AdminOnly = true

ENT.powerKind = "machine"
ENT.refusePhrase = "maintNotMechanic"

-- Machines set these: machineKind (see PLUGIN.faults), powerDemand, phrase, modelConfig, Variables, and optionally
-- filterItem and loopSound.

function ENT:CanOperate(client)
	return ix.plugin.Get("maintenance_department"):CanMaintain(client)
end

if (SERVER) then
	function ENT:OnInitialized()
		ix.plugin.Get("maintenance_department"):AddMachine(self)
	end

	function ENT:IsRunning()
		return self:GetEnabled() and self:GetFault() == 0 and self:GetNetVar("powered", true)
	end

	function ENT:Think()
		if (self.loopSound and self:IsRunning() != (self.loop != nil)) then
			if (self.loop) then
				self.loop:Stop()
				self.loop = nil
			else
				self.loop = CreateSound(self, self.loopSound)
				self.loop:SetSoundLevel(65)
				self.loop:Play()
			end
		end

		self:NextThink(CurTime() + 0.5)

		return true
	end

	function ENT:OnRemove()
		if (self.loop) then
			self.loop:Stop()
		end
	end
else
	function ENT:GetStatus()
		local plugin = ix.plugin.Get("maintenance_department")
		local fault = plugin:GetFault(self)

		if (fault) then
			return L("maintFault_" .. fault.id)
		elseif (!self:GetEnabled()) then
			return L("powerSwitchedOff")
		elseif (!self:GetNetVar("powered", true)) then
			return L("powerOff")
		elseif (self:GetCondition() < plugin.wornCondition) then
			return L("maintWorn")
		elseif (self.filterItem and self:GetFilter() < plugin.cloggedFilter) then
			return L("maintClogged")
		end

		return L("maintRunning")
	end
end
