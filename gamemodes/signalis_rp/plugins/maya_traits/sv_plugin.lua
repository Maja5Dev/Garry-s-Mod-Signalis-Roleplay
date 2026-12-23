local PLUGIN = PLUGIN

-- The effects that have to be set once, everything else gets looked up when it's needed.
function PLUGIN:ApplyTraits(client)
	local character = client:GetCharacter()
	if !character then return end

	-- every client plays everyone's footsteps, so this one can't stay private
	local footsteps = character:GetTraitMultiplier("footsteps")
	client:SetNetVar("traitFootsteps", footsteps != 1 and footsteps or nil)

	for attribID, attribute in pairs(ix.attributes.list) do
		local base = character:GetAttributes()[attribID] or 0
		local boosts = character:GetBoost(attribID)
		local current = boosts and boosts.traits or 0
		local bonus = character:GetTraitBonus(attribID)

		-- stay inside the levels that exist, the weapon knowledge tables have nothing above them
		if bonus != 0 and attribute.maxPossibleValue then
			bonus = math.Clamp(base + bonus, attribute.minPossibleValue or 0, attribute.maxPossibleValue) - base
		end

		if bonus == current then continue end

		if bonus == 0 then
			character:RemoveBoost("traits", attribID)
		else
			character:AddBoost("traits", attribID, bonus)
		end
	end
end

function PLUGIN:PlayerLoadedCharacter(client)
	self:ApplyTraits(client)
end

-- staff can change someone's knowledge, the bonus might not fit anymore or fit again
function PLUGIN:CharacterAttributeUpdated(client, character)
	if IsValid(client) and client:GetCharacter() == character then
		self:ApplyTraits(client)
	end
end

local HIT_DAMAGE = {DMG_CRUSH, DMG_FALL, DMG_CLUB, DMG_SLASH, DMG_BULLET, DMG_BUCKSHOT, DMG_SNIPER}

function PLUGIN:EntityTakeDamage(entity, dmginfo)
	if !entity:IsPlayer() then return end

	local mul = 1

	for _, dmgType in ipairs(HIT_DAMAGE) do
		if dmginfo:IsDamageType(dmgType) then
			mul = entity:GetTraitMultiplier("damage")
			break
		end
	end

	if dmginfo:IsDamageType(DMG_FALL) then
		mul = mul * entity:GetTraitMultiplier("fall")
	end

	if mul != 1 then
		dmginfo:ScaleDamage(mul)
	end
end
