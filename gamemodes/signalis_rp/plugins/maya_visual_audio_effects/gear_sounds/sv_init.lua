
-- the others replace sounds of the game, clients only get those from the addon itself
resource.AddFile("sound/ventrische/quickgrab_foley.mp3")
resource.AddFile("sound/ventrische/slowgrab_foley.mp3")

local LAND_MIN, LAND_HARD = 140, 350

local EMPTY_HANDS = {
	ix_hands = true,
	ix_keys = true
}

-- landing and switching weapons are predicted, sounds made right away wouldn't be heard by the player doing it
local function PlaySound(client, name, level, pitch, volume)
	timer.Simple(0, function()
		if (IsValid(client) and client:Alive() and !client:GetNoDraw()) then
			client:EmitSound(name, level, pitch, volume)
		end
	end)
end

hook.Add("OnPlayerHitGround", "ixGearSounds", function(client, bInWater, bOnFloater, speed)
	if (bInWater or speed < LAND_MIN or client.rappelling or !ix.config.Get("gearSoundsEnabled", true)) then return end

	local volume = math.Clamp(math.Remap(speed, LAND_MIN, LAND_HARD, 0.25, 0.7), 0, 0.7)

	PlaySound(client, "npc/combine_soldier/gear" .. math.random(1, 6) .. ".wav", 65, math.random(92, 108), volume)

	if (speed >= LAND_HARD) then
		PlaySound(client, "physics/body/body_medium_impact_soft" .. math.random(1, 7) .. ".wav", 70, math.random(95, 105), 0.6)
	end
end)

hook.Add("PlayerSpawn", "ixGearSounds", function(client)
	client.ixGearWeapon = nil
end)

hook.Add("PlayerWeaponChanged", "ixGearSounds", function(client, weapon)
	if (!IsValid(weapon)) then return end

	local class = weapon:GetClass()
	local lastClass = client.ixGearWeapon

	client.ixGearWeapon = class

	-- nothing the first time, that's the loadout
	if (!lastClass or lastClass == class or !ix.config.Get("gearSoundsEnabled", true)) then return end

	if (!EMPTY_HANDS[class]) then
		PlaySound(client, "MayaGear.Draw")
	elseif (!EMPTY_HANDS[lastClass]) then
		PlaySound(client, "MayaGear.Holster")
	end
end)
