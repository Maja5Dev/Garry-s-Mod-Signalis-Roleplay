local PLUGIN = PLUGIN

PLUGIN.name = "Screen Fade"
PLUGIN.author = "Maya"
PLUGIN.description = "Lets admins fade the screens of players to black and back, for changing scenes. The chat and middle text stay readable."

local DEFAULT_TIME = 3
local MAX_TIME = 60

ix.lang.AddTable("english", {
	cmdFadeOut = "Fade everyone's screen to black. Staff in noclip don't see it.",
	cmdFadeIn = "Fade everyone's screen back in.",
	cmdFadeOutTarget = "Fade one player's screen to black.",
	cmdFadeInTarget = "Fade one player's screen back in."
})

ix.config.Add("screenFadeLimit", 180, "How many seconds a screen stays black before it fades back in by itself, in case someone is forgotten. 0 turns this off.", nil, {
	data = {min = 0, max = 1800},
	category = "Screen Fade"
})

if (SERVER) then
	util.AddNetworkString("ixScreenFade")

	ix.log.AddType("screenFade", function(client, bOut, target)
		return string.format("%s faded %s the screen of %s", client:Name(), bOut and "out" or "in", target)
	end)

	-- receivers is a player or a table of them
	function PLUGIN:FadeScreen(receivers, bOut, time)
		net.Start("ixScreenFade")
			net.WriteBool(bOut)
			net.WriteFloat(math.Clamp(time or DEFAULT_TIME, 0, MAX_TIME))
		net.Send(receivers)
	end
end

local function AddCommands(name, bOut)
	ix.command.Add(name, {
		description = "@cmd" .. name,
		adminOnly = true,
		arguments = bit.bor(ix.type.number, ix.type.optional),
		OnRun = function(self, client, time)
			local receivers = {}

			for _, v in ipairs(player.GetAll()) do
				-- whoever sets up the scene has to see it, but nobody may stay in the dark
				if (!bOut or !v:IsStaff() or v:GetMoveType() != MOVETYPE_NOCLIP) then
					receivers[#receivers + 1] = v
				end
			end

			PLUGIN:FadeScreen(receivers, bOut, time)
			ix.log.Add(client, "screenFade", bOut, "everyone")
		end
	})

	ix.command.Add(name .. "Target", {
		description = "@cmd" .. name .. "Target",
		adminOnly = true,
		arguments = {ix.type.player, bit.bor(ix.type.number, ix.type.optional)},
		OnRun = function(self, client, target, time)
			PLUGIN:FadeScreen(target, bOut, time)
			ix.log.Add(client, "screenFade", bOut, target:Name())
		end
	})
end

AddCommands("FadeOut", true)
AddCommands("FadeIn", false)

if (CLIENT) then
	local function GetAmount(fade)
		if (fade.time <= 0) then
			return fade.to
		end

		return Lerp(math.Clamp((CurTime() - fade.start) / fade.time, 0, 1), fade.from, fade.to)
	end

	local function StartFade(bOut, time)
		PLUGIN.fade = {
			-- continues from how dark it already is
			from = PLUGIN.fade and GetAmount(PLUGIN.fade) or 0,
			to = bOut and 1 or 0,
			start = CurTime(),
			time = time
		}
	end

	net.Receive("ixScreenFade", function()
		StartFade(net.ReadBool(), net.ReadFloat())
	end)

	-- this is drawn below the chat and everything from HUDPaint
	function PLUGIN:HUDPaintBackground()
		local fade = self.fade
		if (!fade) then return end

		local amount = GetAmount(fade)
		local passed = CurTime() - fade.start - fade.time

		if (passed >= 0) then
			local limit = ix.config.Get("screenFadeLimit", 180)

			if (fade.to == 0) then
				self.fade = nil
				return
			elseif (limit > 0 and passed > limit) then
				StartFade(false, DEFAULT_TIME)
			end
		end

		surface.SetDrawColor(0, 0, 0, amount * 255)
		surface.DrawRect(0, 0, ScrW(), ScrH())
	end
end
