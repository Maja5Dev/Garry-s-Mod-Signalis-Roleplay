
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
	local STEAM_SOUND = "ambient/gas/steam_loop1.wav"

	function ENT:OnInitialized()
		ix.plugin.Get("maintenance_department"):AddMachine(self)
	end

	function ENT:IsRunning()
		return self:GetEnabled() and self:GetFault() == 0 and self:GetNetVar("powered", true)
	end

	-- Escaping gas can be heard until someone seals it
	function ENT:GetLoopSound()
		if (self:IsRunning()) then
			return self.loopSound
		end

		local fault = ix.plugin.Get("maintenance_department"):GetFault(self)

		return fault and fault.effect == "steam" and STEAM_SOUND or nil
	end

	function ENT:Think()
		local sound = self:GetLoopSound()

		if (self.loopPlaying != sound) then
			if (self.loop) then
				self.loop:Stop()
				self.loop = nil
			end

			if (sound) then
				self.loop = CreateSound(self, sound)
				self.loop:SetSoundLevel(65)
				self.loop:Play()
			end

			self.loopPlaying = sound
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
		local fault = ix.plugin.Get("maintenance_department"):GetFault(self)

		if (fault) then
			ix.plugin.Get("electrical_department"):EmitEffect(self, fault.effect)
		end
	end
end
