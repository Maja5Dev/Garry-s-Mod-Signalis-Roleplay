
-- Shared by everything the food and hydroponics department uses. It builds on the electrical department's entities,
-- which already save, wire up and open them.

ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Food Base"
ENT.Category = "Signalis Food"
ENT.Spawnable = false
ENT.AdminOnly = true

ENT.bFoodEntity = true
ENT.refusePhrase = "foodNotWorker"

-- Entities set these: phrase, modelConfig, Variables, powerKind and powerDemand if they use power, and variant if they
-- are only used in a "food" or a "hydroponics" facility. Entities based on ix_food_storage also have a stock.

function ENT:CanOperate(client)
	local plugin = ix.plugin.Get("food_department")

	return plugin:IsUsedHere(self) and plugin:IsWorker(client)
end

if (SERVER) then
	function ENT:OnInitialized()
		ix.plugin.Get("food_department"):AddEntity(self)
	end

	function ENT:Use(activator)
		if (!activator:IsPlayer() or !activator:GetCharacter()) then return end

		if (!ix.plugin.Get("food_department"):IsUsedHere(self)) then
			activator:NotifyLocalized("foodWrongFacility")
			return
		end

		ix.plugin.Get("electrical_department"):OpenPanel(activator, self)
	end
end
