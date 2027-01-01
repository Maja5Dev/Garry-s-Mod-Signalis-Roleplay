local PLUGIN = PLUGIN

PLUGIN.name = "Armor"
PLUGIN.author = "cherrusmh, Maya"
PLUGIN.description = "Makes equipped armor reduce the damage it's meant to protect from."

ix.config.Add("armorProtection", 0.5, "How much of its protection armor gives, 0 turns it off and 1 is the full amount", nil, {
	data = {min = 0, max = 1, decimals = 2},
	category = "Armor"
})

-- how much of each damage type is stopped at full protection, the best match counts
local PLATING = {
	[DMG_BULLET] = 0.35,
	[DMG_BUCKSHOT] = 0.3,
	[DMG_CLUB] = 0.25,
	[DMG_BLAST] = 0.25,
	[DMG_SLASH] = 0.2,
	[DMG_CRUSH] = 0.2,
	[DMG_BURN] = 0.1,
	[DMG_ENERGYBEAM] = 0.1,
	[DMG_PLASMA] = 0.1,
	[DMG_SHOCK] = 0.05
}

-- item uniqueID = what it protects from
PLUGIN.armor = {
	armor_arar = PLATING,
	armor_eulr = PLATING,
	armor_fklr = PLATING,
	armor_klbr = PLATING,
	armor_kncr = PLATING,
	armor_lstr = PLATING,
	armor_replika = PLATING,
	armor_star = PLATING,
	armor_stcr = PLATING,
	armor_stcr_imperial = PLATING
}

if (SERVER) then
	function PLUGIN:GetArmorReduction(client, dmginfo)
		local character = client:GetCharacter()
		local inventory = character and character:GetInventory()
		if (!inventory) then return 0 end

		local best = 0

		for _, item in pairs(inventory:GetItems()) do
			local protection = self.armor[item.uniqueID]

			if (protection and item:GetData("equip")) then
				for dmgType, reduction in pairs(protection) do
					if (reduction > best and dmginfo:IsDamageType(dmgType)) then
						best = reduction
					end
				end
			end
		end

		return best * ix.config.Get("armorProtection", 0.5)
	end

	function PLUGIN:EntityTakeDamage(entity, dmginfo)
		-- armor doesn't help against bleeding out
		if (!entity:IsPlayer() or entity.kahsStatusDamage) then return end

		local reduction = self:GetArmorReduction(entity, dmginfo)

		if (reduction > 0) then
			dmginfo:ScaleDamage(1 - reduction)
		end
	end
end
