
ITEM.name = "Drinkable Base"
ITEM.model = "models/props/cs_office/water_bottle.mdl"
ITEM.width = 1
ITEM.height = 1
ITEM.category = "Consumables"
ITEM.description = "Base drinkable item"

ITEM.addHunger = 0
ITEM.addThirst = 0
ITEM.addHealth = 0
ITEM.addStamina = 0
-- minutes of tiredness it takes away, for the sleep system
ITEM.addSleep = 0
ITEM.eatSound = nil

ITEM.functions.Drink = {
	OnRun = function(itemTable)
		local hunger = itemTable:GetData("addHunger", itemTable.addHunger)
		local thirst = itemTable:GetData("addThirst", itemTable.addThirst)
		local eatSound = itemTable:GetData("eatSound", itemTable.eatSound)
		local addStamina = itemTable:GetData("addStamina", itemTable.addStamina)

		local client = itemTable.player

		if ix.config.Get("hungerThirstSystemEnabled", true) then
			if client.thirst / client:GetMaxThirst() > 0.9 then
				client:NotifyLocalized("You don't need to drink right now.")
				return false
			end

			client:AddHunger(hunger)
			client:AddThirst(thirst)
		end

		client:RestoreStamina(addStamina)

		local addSleep = itemTable:GetData("addSleep", itemTable.addSleep)

		if addSleep != 0 and client.AddSleepiness and ix.config.Get("sleepSystemEnabled", false) then
			client:AddSleepiness(addSleep * 60)
		end

		if eatSound then
			client:EmitSound(eatSound)
		end

		client:SetHealth(math.min(client:Health() + itemTable.addHealth, client:GetMaxHealth()))

		-- alcohol works as the "alcohol" medicine of the advanced healing system, if that plugin is on
		if itemTable.alcoholic and client.KAHS_CanUseHealingItem and ix.config.Get("AdvancedHealingSystemEnabled", true)
		and client:KAHS_CanUseHealingItem("alcohol") then
			client:KAHS_UseHealingItem(client, itemTable.uniqueID, "alcohol")
		end

		-- getting drunk and hangovers, see the provisions plugin
		hook.Run("PlayerDrank", client, itemTable)

		return true
	end,
}
