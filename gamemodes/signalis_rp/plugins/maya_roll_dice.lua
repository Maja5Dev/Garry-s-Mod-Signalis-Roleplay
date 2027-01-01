local PLUGIN = PLUGIN

PLUGIN.name = "Roll Dice"
PLUGIN.author = "Maya"
PLUGIN.description = "Adds /RollD for rolling several dice with a bonus, /RollD 2 6 3 rolls 2d6 + 3."

local MAX_DICE = 20
local MAX_SIDES = 1000
local MAX_BONUS = 1000

ix.lang.AddTable("english", {
	cmdRollD = "Roll a number of dice with this many sides and add a bonus. Rolls one six-sided die if you leave everything out."
})

if (SERVER) then
	ix.log.AddType("rollDice", function(client, text)
		return string.format("%s rolled %s", client:Name(), text)
	end)
end

function PLUGIN:InitializedChatClasses()
	ix.chat.Register("rolld", {
		format = "** %s rolls %s",
		color = Color(155, 111, 176),
		CanHear = ix.config.Get("chatRange", 280),
		deadCanChat = true
	})
end

-- shows the description instead of the name of strangers
function PLUGIN:IsRecognizedChatType(chatType)
	if (chatType == "rolld") then
		return true
	end
end

local OPTIONAL_NUMBER = bit.bor(ix.type.number, ix.type.optional)

ix.command.Add("RollD", {
	description = "@cmdRollD",
	alias = "RollDice",
	arguments = {OPTIONAL_NUMBER, OPTIONAL_NUMBER, OPTIONAL_NUMBER},
	OnRun = function(self, client, dice, sides, bonus)
		if ((client.ixNextDiceRoll or 0) > CurTime()) then return end
		client.ixNextDiceRoll = CurTime() + 1

		dice = math.Clamp(math.floor(dice or 1), 1, MAX_DICE)
		sides = math.Clamp(math.floor(sides or 6), 2, MAX_SIDES)
		bonus = math.Clamp(math.floor(bonus or 0), -MAX_BONUS, MAX_BONUS)

		local total, rolls = bonus, {}

		for i = 1, dice do
			rolls[i] = math.random(1, sides)
			total = total + rolls[i]
		end

		local bonusText = bonus == 0 and "" or string.format(" %s %d", bonus > 0 and "+" or "-", math.abs(bonus))
		local text = string.format("%dd%d%s and gets %d", dice, sides, bonusText, total)

		-- a single die without a bonus is already the total
		if (dice > 1 or bonus != 0) then
			text = text .. string.format(" (%s%s)", table.concat(rolls, " + "), bonusText)
		end

		ix.chat.Send(client, "rolld", text .. ".")
		ix.log.Add(client, "rollDice", text)
	end
})
