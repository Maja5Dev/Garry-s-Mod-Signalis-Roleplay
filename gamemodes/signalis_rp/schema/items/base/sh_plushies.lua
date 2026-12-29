
ITEM.name = "Plushie Base"
ITEM.model = "models/signalis_rp/teddy_bear.mdl"
ITEM.width = 1
ITEM.height = 1
ITEM.category = "Miscellaneous"
ITEM.description = "Base plushie item"

-- sanity a hug gives back, needs the sanity plugin
ITEM.hugSanity = 3
-- seconds until hugging any plushie helps again
ITEM.hugCooldown = 300
-- what it's called in the chat message
ITEM.hugName = "plushie"

ITEM.functions.Hug = {
	icon = "icon16/heart.png",
	OnRun = function(item)
		local client = item.player

		-- stops the chat from being spammed
		if (client.ixNextHug or 0) > CurTime() then
			return false
		end

		client.ixNextHug = CurTime() + 5

		ix.chat.Send(client, "me", "hugs the " .. item.hugName .. ".")

		if client.AddSanity and (client.ixNextHugSanity or 0) <= CurTime() then
			client.ixNextHugSanity = CurTime() + item.hugCooldown
			client:AddSanity(item.hugSanity)
		end

		return false
	end
}
