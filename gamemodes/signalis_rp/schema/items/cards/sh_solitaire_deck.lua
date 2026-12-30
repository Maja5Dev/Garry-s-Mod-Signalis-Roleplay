
ITEM.name = "Deck of cards"
ITEM.model = Model("models/eternalis/items/solitaire/solitaire_card_pack.mdl")
ITEM.description = "A deck of solitaire cards."

ITEM.skin = 0
ITEM.weight = 0.1

-- cards that were taken out are kept in the "out" data
function ITEM:GetCardsLeft()
	local out, cards = self:GetData("out", {}), {}

	for suit = 1, 4 do
		for rank = 1, 13 do
			local id = suit .. "_" .. rank

			if !out[id] then
				cards[#cards + 1] = {id = id, suit = suit, rank = rank}
			end
		end
	end

	if !out["5_1"] then
		cards[#cards + 1] = {id = "5_1", suit = 5, rank = 1}
	end

	return cards
end

ITEM.functions.Draw = {
	name = "Draw a card",
	icon = "icon16/page_white_go.png",
	OnRun = function(item)
		local client = item.player
		local cards = item:GetCardsLeft()
		local card = cards[math.random(#cards)]

		if !card then return false end

		local success, message = client:GetCharacter():GetInventory():Add("solitaire_card", 1, {
			suit = card.suit,
			rank = card.rank,
			deck = item.id
		})

		if !success then
			client:NotifyLocalized(message or "noFit")
			return false
		end

		local out = table.Copy(item:GetData("out", {}))
		out[card.id] = true
		item:SetData("out", out)

		ix.chat.Send(client, "me", "draws a card from the deck.")

		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and #item:GetCardsLeft() > 0
	end
}

ITEM.functions.Gather = {
	name = "Put cards back",
	icon = "icon16/arrow_undo.png",
	OnRun = function(item)
		local client = item.player
		local out = table.Copy(item:GetData("out", {}))

		for _, v in pairs(client:GetCharacter():GetInventory():GetItems()) do
			if v.uniqueID == "solitaire_card" and v:GetData("deck") == item.id then
				out[v:GetData("suit", 1) .. "_" .. v:GetData("rank", 1)] = nil
				v:Remove()
			end
		end

		item:SetData("out", out)
		ix.chat.Send(client, "me", "puts cards back and shuffles the deck.")

		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and !table.IsEmpty(item:GetData("out", {}))
	end
}
