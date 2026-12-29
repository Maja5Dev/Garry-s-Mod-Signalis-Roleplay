local PLUGIN = PLUGIN

PLUGIN.name = "Jump Stamina"
PLUGIN.author = "Maya"
PLUGIN.description = "Stops players from jumping over and over, separate from the running stamina. Ported from Breach 2."

ix.config.Add("jumpStaminaDrain", 5, "How much jump stamina (out of 100) is lost every 0.05 seconds while going up in a jump. 0 turns it off.", nil, {
	data = {min = 0, max = 20, decimals = 1},
	category = "characters"
})

ix.config.Add("jumpStaminaRegeneration", 1, "How much jump stamina (out of 100) is regained every 0.05 seconds.", nil, {
	data = {min = 0.1, max = 20, decimals = 1},
	category = "characters"
})

ix.config.Add("jumpStaminaCooldown", 3, "How many seconds a player can't jump for after running out of jump stamina.", nil, {
	data = {min = 0.5, max = 15, decimals = 1},
	category = "characters"
})

local MAX_STAMINA = 100
local MIN_STAMINA = 20 -- can't jump below this
local INTERVAL = 0.05

-- dropping the key like the healing system does, so the jump power of the class doesn't get overwritten
-- only on the ground, it's also used for swimming up
function PLUGIN:StartCommand(client, cmd)
	if (client:GetLocalVar("jumpTired") and client:OnGround() and client:GetMoveType() == MOVETYPE_WALK) then
		cmd:RemoveKey(IN_JUMP)
	end
end

if (SERVER) then
	local function IsJumping(client)
		return !client:OnGround() and client:GetVelocity().z > 0 and client:GetMoveType() == MOVETYPE_WALK
			and client:WaterLevel() < 2 and !client:InVehicle() and !client.rappelling
	end

	local function UpdateStamina(client)
		local offset = IsJumping(client) and -ix.config.Get("jumpStaminaDrain", 5) or ix.config.Get("jumpStaminaRegeneration", 1)
		-- injuries, stimulants and traits count here too
		offset = hook.Run("AdjustStaminaOffset", client, offset) or offset

		client.ixJumpStamina = math.Clamp((client.ixJumpStamina or MAX_STAMINA) + offset, 0, MAX_STAMINA)

		local bTired = client:GetLocalVar("jumpTired", false)

		if (!bTired and client.ixJumpStamina < MIN_STAMINA) then
			client.ixNextJump = CurTime() + ix.config.Get("jumpStaminaCooldown", 3)
			client:SetLocalVar("jumpTired", true)
		elseif (bTired and client.ixJumpStamina >= MIN_STAMINA and (client.ixNextJump or 0) <= CurTime()) then
			client:SetLocalVar("jumpTired", nil)
		end
	end

	timer.Create("ixJumpStamina", INTERVAL, 0, function()
		for _, client in ipairs(player.GetAll()) do
			if (client:Alive() and client:GetCharacter()) then
				UpdateStamina(client)
			end
		end
	end)

	function PLUGIN:PlayerSpawn(client)
		client.ixJumpStamina = MAX_STAMINA

		if (client:GetLocalVar("jumpTired")) then
			client:SetLocalVar("jumpTired", nil)
		end
	end
end
