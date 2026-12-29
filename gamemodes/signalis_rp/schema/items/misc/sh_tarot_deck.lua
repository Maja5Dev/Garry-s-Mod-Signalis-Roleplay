
ITEM.name = "Tarot deck"
ITEM.model = Model("models/signalis_rp/signalis_tarot_deck.mdl")
ITEM.description = "A worn deck of tarot cards. The Nation does not approve of fortune telling."
ITEM.skin = 0

ITEM.weight = 0.2

local cards = {"the Moon", "the Sun", "the Star", "Death", "the Lovers", "the Tower"}

ITEM.functions.Draw = {
	icon = "icon16/eye.png",
	OnRun = function(item)
		local client = item.player

		if (client.ixNextTarotDraw or 0) > CurTime() then
			return false
		end

		client.ixNextTarotDraw = CurTime() + 3

		local card = cards[math.random(#cards)]
		local position = math.random(2) == 1 and "upright" or "reversed"

		ix.chat.Send(client, "me", "draws a card from the tarot deck. It's " .. card .. ", " .. position .. ".")

		return false
	end
}
