local PLUGIN = PLUGIN

PLUGIN.name = "Gas Zones"
PLUGIN.author = "thinpress, Maya"
PLUGIN.description = "Adds a gas area type that hurts everyone who isn't wearing a gasmask."

-- equipped items that filter the air
PLUGIN.masks = {
	gasmask = true,
	ava_suit = true
}

ix.lang.AddTable("english", {
	gasArea = "Gas",
	gasEntered = "A foul odor climbs through your nostrils and makes you cough, you're breathing in tainted air.",
	gasLeft = "You finally catch a breath of fresh air."
})

ix.config.Add("gasDamage", 5, "How much damage gas zones do each time they hurt someone", nil, {
	data = {min = 0, max = 100},
	category = "Gas Zones"
})
ix.config.Add("gasDamageInterval", 5, "How many seconds between each time gas zones hurt someone", nil, {
	data = {min = 1, max = 60},
	category = "Gas Zones"
})

function PLUGIN:SetupAreaProperties()
	ix.area.AddType("gas", "gasArea")
end

if (SERVER) then
	function PLUGIN:HasGasProtection(client)
		for _, item in pairs(client:GetCharacter():GetInventory():GetItems()) do
			if (self.masks[item.uniqueID] and item:GetData("equip")) then
				return true
			end
		end

		return false
	end

	-- client:GetArea() only knows one area, so it would miss gas inside of a bigger one
	function PLUGIN:IsInGas(client)
		local position = client:GetPos() + client:OBBCenter()

		for _, info in pairs(ix.area.stored) do
			if (info.type == "gas" and position:WithinAABox(info.startPosition, info.endPosition)) then
				return true
			end
		end

		return false
	end

	function PLUGIN:GasThink()
		for _, client in ipairs(player.GetAll()) do
			if (!client:GetCharacter() or !client:Alive() or client:GetMoveType() == MOVETYPE_NOCLIP) then
				client.ixInGas = nil
				continue
			end

			local bInGas = self:IsInGas(client) and !self:HasGasProtection(client)

			if (bInGas != (client.ixInGas or false)) then
				client.ixInGas = bInGas
				client:ChatNotifyLocalized(bInGas and "gasEntered" or "gasLeft")

				-- some time to put the mask on or leave
				client.ixNextGasDamage = CurTime() + ix.config.Get("gasDamageInterval", 5)
				client.ixNextGasCough = 0
			end

			if (!bInGas) then continue end

			if (client.ixNextGasCough <= CurTime()) then
				client.ixNextGasCough = CurTime() + math.random(6, 12)
				client:EmitSound("ambient/voices/cough" .. math.random(1, 4) .. ".wav", 65)
			end

			if (client.ixNextGasDamage <= CurTime()) then
				client.ixNextGasDamage = CurTime() + ix.config.Get("gasDamageInterval", 5)

				local damage = ix.config.Get("gasDamage", 5)

				if (damage > 0) then
					local dmginfo = DamageInfo()
					dmginfo:SetDamage(damage)
					dmginfo:SetDamageType(DMG_NERVEGAS)
					dmginfo:SetAttacker(game.GetWorld())
					dmginfo:SetInflictor(game.GetWorld())
					client:TakeDamageInfo(dmginfo)
				end
			end
		end
	end

	timer.Create("ixGasZones", 1, 0, function()
		PLUGIN:GasThink()
	end)
end
