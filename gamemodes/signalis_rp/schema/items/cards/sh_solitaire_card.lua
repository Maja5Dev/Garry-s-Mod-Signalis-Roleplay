
ITEM.name = "Playing card"
ITEM.model = Model("models/eternalis/items/solitaire/solitaire_card_joker.mdl")
ITEM.description = "A single card out of a solitaire deck."

ITEM.skin = 0
ITEM.weight = 0.01

local suits = {"branches", "diamonds", "hearts", "spades", "joker"}

-- the suit and rank are set by the deck it was drawn from
function ITEM:GetModel()
	return "models/eternalis/items/solitaire/solitaire_card_" .. (suits[self:GetData("suit", 5)] or "joker") .. ".mdl"
end

function ITEM:GetSkin()
	return self:GetData("rank", 1) - 1
end

ITEM.functions.Show = {
	icon = "icon16/eye.png",
	OnRun = function(item)
		local suit = suits[item:GetData("suit", 5)] or "joker"

		ix.chat.Send(item.player, "me", suit == "joker" and "shows a joker." or
			"shows a card: number " .. item:GetData("rank", 1) .. " of " .. suit .. ".")

		return false
	end
}
