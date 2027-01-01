local PLUGIN = PLUGIN

PLUGIN.name = "Intercom"
PLUGIN.author = "Maya"
PLUGIN.description = "Wall intercoms that players can make announcements with. They can be wired to the power grid."

PLUGIN.model = "models/signalis_rp/intercom.mdl"
PLUGIN.useDistance = 96
PLUGIN.maxLength = 250

local COLOR = Color(214, 92, 68)
local CHIME = "eternalis/environment/intercom_chime.wav"

ix.util.Include("sv_plugin.lua")

ix.lang.AddTable("english", {
	intercom = "Intercom",
	intercomDesc = "A talk box that is connected to every speaker in the facility.",
	intercomNoPower = "It has no power.",
	intercomReady = "Ready",
	intercomHint = "What do you want to announce?",
	intercomSend = "Announce",
	intercomCancel = "Cancel",
	intercomTooFar = "You are too far from the intercom.",
	intercomWait = "The line is busy, wait %d seconds."
})

ix.config.Add("intercomCooldown", 10, "How many seconds have to pass between two announcements.", nil, {
	data = {min = 0, max = 600},
	category = "Intercom"
})

ix.config.Add("intercomChime", true, "Whether a chime plays before announcements.", nil, {
	category = "Intercom"
})

-- It works without a wire unless the electricalOthersNeedWire config is on
function PLUGIN:HasPower(entity)
	return entity:GetNetVar("powered", true)
end

function PLUGIN:InitializedChatClasses()
	-- no prefix, so it can only be sent with an intercom
	ix.chat.Register("intercom", {
		format = "[INTERCOM] %s announces \"%s\"",
		color = COLOR,
		OnChatAdd = function(self, speaker, text)
			local name = hook.Run("GetCharacterName", speaker, "intercom") or (IsValid(speaker) and speaker:Name() or L("someone"))

			chat.AddText(self.color, string.format(self.format, name, text))

			if (ix.config.Get("intercomChime", true)) then
				surface.PlaySound(CHIME)
			end
		end
	})
end

-- shows the description instead of the name of strangers
function PLUGIN:IsRecognizedChatType(chatType)
	if (chatType == "intercom") then
		return true
	end
end

if (CLIENT) then
	net.Receive("ixIntercom", function()
		local intercom = net.ReadEntity()

		if (IsValid(PLUGIN.panel)) then
			PLUGIN.panel:Remove()
		end

		PLUGIN.panel = Derma_StringRequest(L("intercom"), L("intercomHint"), "", function(text)
			if (!text:find("%S")) then return end

			net.Start("ixIntercom")
				net.WriteEntity(intercom)
				net.WriteString(text:utf8sub(1, PLUGIN.maxLength))
			net.SendToServer()
		end, nil, L("intercomSend"), L("intercomCancel"))
	end)
end
