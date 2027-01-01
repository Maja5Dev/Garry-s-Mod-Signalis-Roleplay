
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
-- filterItem, loopSound and loopSoundVolume.

function ENT:CanOperate(client)
	return ix.plugin.Get("maintenance_department"):CanMaintain(client)
end

function ENT:GetFaultPhrases()
	local phrases = {}

	for i, fault in ipairs(ix.plugin.Get("maintenance_department").faults[self.machineKind]) do
		phrases[i] = "maintFault_" .. fault.id
	end

	return phrases
end

if (SERVER) then
	function ENT:OnInitialized()
		ix.plugin.Get("maintenance_department"):AddMachine(self)
	end
else
	local STEAM_SOUND = "eternalis/environment/ambience/loops/steam_pipes.wav"

	function ENT:IsRunning()
		return self:GetEnabled() and self:GetFault() == 0 and self:GetNetVar("powered", true)
	end

	-- Escaping gas can be heard until someone seals it
	function ENT:GetLoopSound()
		if (self:IsRunning()) then
			return self.loopSound, 65, self.loopSoundVolume
		end

		local fault = ix.plugin.Get("maintenance_department"):GetFault(self)

		if (fault and fault.effect == "steam") then
			return STEAM_SOUND, 65, 0.7
		end
	end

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

	function ENT:GetLampState()
		local plugin = ix.plugin.Get("maintenance_department")

		if (self:GetFault() != 0) then
			return "fault"
		elseif (!self:GetEnabled() or !self:GetNetVar("powered", true)) then
			return
		end

		return (self:GetCondition() < plugin.wornCondition
			or self.filterItem and self:GetFilter() < plugin.cloggedFilter) and "warning" or "running"
	end

	-- Smoke, steam and leaks show what's wrong from across the room
	function ENT:Think()
		self:UpdateLoop(self:GetLoopSound())

		local fault = ix.plugin.Get("maintenance_department"):GetFault(self)

		if (fault) then
			ix.plugin.Get("electrical_department"):EmitEffect(self, fault.effect)
		end
	end
end
