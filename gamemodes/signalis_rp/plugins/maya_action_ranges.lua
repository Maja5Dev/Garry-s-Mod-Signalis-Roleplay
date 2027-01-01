local PLUGIN = PLUGIN

PLUGIN.name = "Action Ranges"
PLUGIN.author = "Maya"
PLUGIN.description = "Adds quieter and louder versions of /Me and /It."

ix.lang.AddTable("english", {
	cmdMeFar = "Perform a physical action that can be noticed from further away.",
	cmdMeFarFar = "Perform a physical action that can be noticed from very far away.",
	cmdItClose = "Make something perform an action that only people right next to you notice.",
	cmdItFar = "Make something perform an action that can be noticed from further away.",
	cmdItFarFar = "Make something perform an action that can be noticed from very far away."
})

-- Compared to the chat range. /Me and /It are at 2, /Mec is at 0.5.
ix.config.Add("actionRangeClose", 0.5, "How far /ItClose reaches, multiplied by the chat range.", nil, {
	data = {min = 0.1, max = 20, decimals = 1},
	category = "chat"
})
ix.config.Add("actionRangeFar", 4, "How far /MeFar and /ItFar reach, multiplied by the chat range.", nil, {
	data = {min = 0.1, max = 20, decimals = 1},
	category = "chat"
})
ix.config.Add("actionRangeFarFar", 8, "How far /MeFarFar and /ItFarFar reach, multiplied by the chat range.", nil, {
	data = {min = 0.1, max = 20, decimals = 1},
	category = "chat"
})

-- bAction: has the name of who does it in front, like /Me
-- shade: added to the normal chat color, far ones stand out more
local TYPES = {
	mefar = {bAction = true, config = "actionRangeFar", shade = 20, prefix = {"/MeFar", "/MeF"}, description = "@cmdMeFar"},
	mefarfar = {bAction = true, config = "actionRangeFarFar", shade = 40, prefix = {"/MeFarFar", "/MeFF"}, description = "@cmdMeFarFar"},
	itclose = {config = "actionRangeClose", shade = -35, prefix = {"/ItClose", "/ItC"}, description = "@cmdItClose"},
	itfar = {config = "actionRangeFar", shade = 20, prefix = {"/ItFar", "/ItF"}, description = "@cmdItFar"},
	itfarfar = {config = "actionRangeFarFar", shade = 40, prefix = {"/ItFarFar", "/ItFF"}, description = "@cmdItFarFar"}
}

local function GetShadedColor(shade)
	local color = ix.config.Get("chatColor")

	return Color(
		math.Clamp(color.r + shade, 0, 255),
		math.Clamp(color.g + shade, 0, 255),
		math.Clamp(color.b + shade, 0, 255)
	)
end

function PLUGIN:InitializedChatClasses()
	for chatType, info in pairs(TYPES) do
		local class = {
			prefix = info.prefix,
			description = info.description,
			indicator = "chatPerforming",
			deadCanChat = true,
			-- read every time, so changing the config works right away
			CanHear = function(self, speaker, listener)
				local range = ix.config.Get("chatRange", 280) * ix.config.Get(info.config)

				return speaker:GetPos():DistToSqr(listener:GetPos()) <= range * range
			end
		}

		if (info.bAction) then
			class.format = "** %s %s"
			class.GetColor = function()
				return GetShadedColor(info.shade)
			end
		else
			class.OnChatAdd = function(self, speaker, text)
				chat.AddText(GetShadedColor(info.shade), "** " .. text)
			end
		end

		ix.chat.Register(chatType, class)
	end
end

-- shows the description instead of the name of strangers
function PLUGIN:IsRecognizedChatType(chatType)
	if (TYPES[chatType] and TYPES[chatType].bAction) then
		return true
	end
end
