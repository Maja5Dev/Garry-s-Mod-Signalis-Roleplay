
ITEM.name = "Dice Base"
ITEM.model = "models/signalis_rp/d6.mdl"
ITEM.width = 1
ITEM.height = 1
ITEM.category = "Miscellaneous"
ITEM.description = "Base dice item"

ITEM.sides = 6

ITEM.functions.Roll = {
	icon = "icon16/arrow_refresh.png",
	OnRun = function(item)
		local client = item.player

		if (client.ixNextDiceRoll or 0) > CurTime() then
			return false
		end

		client.ixNextDiceRoll = CurTime() + 1

		local value = math.random(1, item.sides)

		ix.chat.Send(client, "roll", tostring(value), nil, nil, {
			max = item.sides
		})
		ix.log.Add(client, "roll", value, item.sides)

		return false
	end
}
