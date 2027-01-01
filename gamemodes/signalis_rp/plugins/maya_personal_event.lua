local PLUGIN = PLUGIN

PLUGIN.name = "Personal Events"
PLUGIN.author = "Chancer, Trade, Haven, Maya"
PLUGIN.description = "Lets admins describe something that only one player notices."

ix.lang.AddTable("english", {
	cmdPit = "Describe something that only one player notices.",
	cmdPitb = "Describe something that only one player notices, in the second color.",
	pitSentTo = "[to %s] ",
	pitNoText = "Write what the player should notice."
})

ix.config.Add("pitColor", Color(30, 233, 247), "Chat color for /Pit.", nil, {
	category = "chat"
})
ix.config.Add("pitbColor", Color(200, 200, 230), "Chat color for /Pitb.", nil, {
	category = "chat"
})

if (SERVER) then
	ix.log.AddType("personalEvent", function(client, text, target)
		return string.format("%s sent a personal event to %s: %s", client:Name(), target, text)
	end)
end

local function addPersonalEvent(name, chatType, colorConfig, alias)
	-- no prefix, so it can only be sent with the command
	ix.chat.Register(chatType, {
		deadCanChat = true,
		OnChatAdd = function(self, speaker, text, bAnonymous, data)
			-- only the admin sees who it was sent to
			local target = speaker == LocalPlayer() and data.target and L("pitSentTo", data.target) or ""

			chat.AddText(ix.config.Get(colorConfig), target .. "— " .. text)
		end
	})

	ix.command.Add(name, {
		description = "@cmd" .. name,
		alias = alias,
		adminOnly = true,
		-- typing it shouldn't warn the players nearby
		bNoIndicator = true,
		arguments = {ix.type.player, ix.type.text},
		OnRun = function(self, client, target, text)
			-- Helix gives an empty string when nothing was written
			if (!text:find("%S")) then
				return "@pitNoText"
			end

			local receivers = {client}

			if (target != client) then
				receivers[2] = target
			end

			-- returns the text the way it was sent
			text = ix.chat.Send(client, chatType, text, false, receivers, {target = target:Name()})

			if (text) then
				ix.log.Add(client, "personalEvent", text, target:Name())
			end
		end
	})
end

addPersonalEvent("Pit", "pit", "pitColor", "PersonalEvent")
addPersonalEvent("Pitb", "pitb", "pitbColor")
