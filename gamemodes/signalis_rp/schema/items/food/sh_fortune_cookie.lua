
ITEM.name = "Fortune cookie"
ITEM.model = Model("models/signalis_rp/fortune_cookie.mdl")
ITEM.description = "A brittle cookie with a slip of paper inside."

ITEM.addHunger = -5
ITEM.addThirst = 2
ITEM.addHealth = 0
ITEM.addStamina = 0
ITEM.eatSound = "foodsounds/crunch1.wav"
ITEM.weight = 0.05

local fortunes = {
	"Remember our promise.",
	"You will find what you lost, but not where you left it.",
	"Somebody is thinking about you.",
	"A long journey ends where it began.",
	"Do not answer the radio tonight.",
	"Work hard and the Nation will provide.",
	"You have been here before.",
	"The next door is the right one.",
	"Rest. It is not your turn yet.",
	"LUCK"
}

function ITEM:OnEaten(client)
	client:ChatPrint("The slip of paper says: \"" .. fortunes[math.random(#fortunes)] .. "\"")
end
