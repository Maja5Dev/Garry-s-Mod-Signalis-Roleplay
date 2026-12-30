local PLUGIN = PLUGIN

PLUGIN.name = "No Moonwalking"
PLUGIN.author = "Survivor, Maya"
PLUGIN.description = "Stops players from sprinting backwards at full speed."

ix.config.Add("backwardsSpeed", 0.5, "Sprint speed multiplier while going backwards, never slower than walking", nil, {
	data = {min = 0.1, max = 1, decimals = 2},
	category = "characters"
})

-- multiplies like the healing system does, so class speed and stamina don't overwrite it
function PLUGIN:SetupMove(client, mv)
	if (client:GetMoveType() == MOVETYPE_NOCLIP or !mv:KeyDown(IN_SPEED) or !mv:KeyDown(IN_BACK) or mv:KeyDown(IN_FORWARD)) then return end

	local speed = math.max(mv:GetMaxClientSpeed() * ix.config.Get("backwardsSpeed", 0.5), client:GetWalkSpeed())

	if (speed < mv:GetMaxClientSpeed()) then
		mv:SetMaxClientSpeed(speed)
		mv:SetMaxSpeed(math.min(mv:GetMaxSpeed(), speed))
	end
end
