local PLUGIN = PLUGIN

PLUGIN.name = "Middle Text"
PLUGIN.author = "Riggs.mackay, Maya"
PLUGIN.description = "Lets admins write event messages across the players' screens."

local MAX_LENGTH = 300
local LETTER_TIME = 0.05
local FADE_TIME = 1

ix.lang.AddTable("english", {
	cmdMiddleText = "Write a message on everyone's screen.",
	cmdMiddleTextTarget = "Write a message on one player's screen.",
	middleTextTooLong = "The message can't be longer than %d characters."
})

ix.config.Add("middleTextSound", "music/stingers/hl1_stinger_song16.mp3", "The sound that plays with middle text, leave empty for none", nil, {
	category = "Middle Text"
})
ix.config.Add("middleTextTime", 8, "How many seconds middle text stays after it's fully written", nil, {
	data = {min = 1, max = 60},
	category = "Middle Text"
})

if (SERVER) then
	util.AddNetworkString("ixMiddleText")

	ix.log.AddType("middleText", function(client, text, target)
		return string.format("%s sent middle text to %s: %s", client:Name(), target, text)
	end)

	-- receivers is a player or a table of them
	function PLUGIN:SendMiddleText(receivers, text)
		net.Start("ixMiddleText")
			net.WriteString(text)
		net.Send(receivers)
	end
end

ix.command.Add("MiddleText", {
	description = "@cmdMiddleText",
	adminOnly = true,
	arguments = ix.type.text,
	OnRun = function(self, client, text)
		if (text:utf8len() > MAX_LENGTH) then
			return "@middleTextTooLong", MAX_LENGTH
		end

		PLUGIN:SendMiddleText(player.GetAll(), text)
		ix.log.Add(client, "middleText", text, "everyone")
	end
})

ix.command.Add("MiddleTextTarget", {
	description = "@cmdMiddleTextTarget",
	adminOnly = true,
	arguments = {ix.type.player, ix.type.text},
	OnRun = function(self, client, target, text)
		if (text:utf8len() > MAX_LENGTH) then
			return "@middleTextTooLong", MAX_LENGTH
		end

		PLUGIN:SendMiddleText(target, text)
		ix.log.Add(client, "middleText", text, target:Name())
	end
})

if (CLIENT) then
	function PLUGIN:LoadFonts(font, genericFont)
		surface.CreateFont("ixMiddleText", {
			font = "Times New Roman",
			size = ScreenScale(9),
			extended = true,
			weight = 600
		})
	end

	net.Receive("ixMiddleText", function()
		local text = net.ReadString()
		local length = text:utf8len()

		-- a new message replaces the old one
		PLUGIN.message = {
			text = text,
			length = length,
			start = CurTime(),
			finish = CurTime() + length * LETTER_TIME + ix.config.Get("middleTextTime", 8)
		}

		local snd = ix.config.Get("middleTextSound", "")

		if (snd != "") then
			surface.PlaySound(snd)
		end
	end)

	function PLUGIN:HUDPaint()
		local message = self.message
		if (!message) then return end

		local left = message.finish + FADE_TIME - CurTime()

		if (left <= 0) then
			self.message = nil
			return
		end

		local letters = math.min(math.floor((CurTime() - message.start) / LETTER_TIME), message.length)
		if (letters < 1) then return end

		-- wrapped by the whole text, so words don't jump to the next line while they're being written
		if (!message.lines or message.width != ScrW()) then
			message.width = ScrW()
			message.lines = ix.util.WrapText(message.text, ScrW() * 0.7, "ixMiddleText")
		end

		local alpha = math.Clamp(left / FADE_TIME, 0, 1) * 255
		local y = ScrH() / 1.25
		local height = draw.GetFontHeight("ixMiddleText")

		for _, line in ipairs(message.lines) do
			if (letters < 1) then break end

			draw.SimpleTextOutlined(line:utf8sub(1, letters), "ixMiddleText", ScrW() / 2, y, ColorAlpha(color_white, alpha),
				TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, ColorAlpha(color_black, alpha))

			letters = letters - line:utf8len()
			y = y + height
		end
	end
end
