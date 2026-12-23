
ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Sink"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.phrase = "maintSink"
ENT.modelConfig = "maintenanceSinkModel"

if (SERVER) then
	local DRINK_TIME = 3
	local THIRST = -30 -- the same as a bottle of water
	local TAP_SOUND = "ambient/water/drip2.wav"
	local DRINK_SOUND = "npc/barnacle/barnacle_gulp2.wav"

	local function CanDrink(client)
		if (!ix.plugin.Get("maintenance_department"):HasWater()) then
			client:NotifyLocalized("maintNoWater")
			return false
		end

		if (ix.config.Get("hungerThirstSystemEnabled", true) and client.thirst
		and client.thirst / client:GetMaxThirst() > 0.9) then
			client:NotifyLocalized("maintNotThirsty")
			return false
		end

		return true
	end

	function ENT:Use(activator)
		if (!activator:IsPlayer() or !activator:GetCharacter()) then return end

		self:EmitSound(TAP_SOUND, 60)

		ix.plugin.Get("electrical_department").DoTimed(activator, self, "maintActionDrink", DRINK_TIME, function()
			return CanDrink(activator)
		end, function()
			local plugin = ix.plugin.Get("maintenance_department")

			activator:EmitSound(DRINK_SOUND, 60)

			if (ix.config.Get("hungerThirstSystemEnabled", true)) then
				activator:AddThirst(THIRST)
			end

			if (plugin:IsWaterCold()) then
				plugin:ChillWithWater(activator)
			end
		end, true)
	end
else
	function ENT:GetStatus()
		local plugin = ix.plugin.Get("maintenance_department")

		if (!plugin:HasWater()) then
			return L("maintWaterNone")
		end

		return L(plugin:IsWaterCold() and "maintWaterCold" or "maintWaterWarm")
	end
end
