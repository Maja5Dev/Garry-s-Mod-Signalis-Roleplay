
local meta = FindMetaTable("Player")

function meta:IsFemale()
	local character = self:GetCharacter()

	if character then
		local class = ix.class.GetClass(character.vars.class)

		if class then
			local model = Schema:GetNormalModel(self:GetModel())

			for k,v in pairs(class.models) do
				if v.mdl == model then
					if v.gender then
						return v.gender == "female"
					end
					break
				end
			end
		end

		if self:IsReplika() then
			-- the imperial one too
			return !string.find(character.vars.class, "adlr", 1, true)
		end
	end

	-- a model the class doesn't have, set by an admin or from an older character
	local model = self:GetModel() or ""

	return string.find(model, "_f%.mdl$") != nil or string.find(model, "female", 1, true) != nil
end

-- bleeding or low on health, from the same point as the low health effects
function meta:IsInBadShape()
	if self:Health() <= self:GetMaxHealth() * ix.config.Get("lowHealthEffectsHealthThreshold", 25) / 100 then
		return true
	end

	-- from the healing system, only the server knows these
	for _, v in ipairs(self.healthStatuses or {}) do
		if v.bleeding or v.name == "bloodloss" then
			return true
		end
	end

	return false
end

function meta:GetCoughSound()
	if !self:IsFemale() then
		return table.Random(SIGNALIS_MALE_COUGH_SOUNDS)
	end

	return table.Random(self:IsInBadShape() and SIGNALIS_FEMALE_BAD_COUGH_SOUNDS or SIGNALIS_FEMALE_COUGH_SOUNDS)
end

function meta:IsReplika()
	if self:Team() == FACTION_REPLIKA then return true end

	local character = self:GetCharacter()
	return character != nil and string.find((character.vars.class or ""):lower(), "replika") != nil
end

function meta:GetPitch()
	local character = self:GetCharacter()
	if character then
		local class = ix.class.GetClass(character.vars.class)

		-- some classes have a voice, everyone else picked theirs
		return class and class.talkPitch or character.vars.pitch or 100
	end

	return 100
end

function meta:GetTalkPitchAndSpeed()
	local character = self:GetCharacter()
	if character then
		local class = ix.class.GetClass(character.vars.class)

		return class and class.talkPitch or character.vars.pitch or 100,
			class and class.talkSpeed or character.vars.talkspeed or 1
	end

	return 100, 1
end

function meta:IsBioresonant()
	local character = self:GetCharacter()
	if character then
		local bioresonance = character:GetData("bioresonance", nil)
		if bioresonance then
			return bioresonance >= 1
		end

		local classTable = ix.class.GetClass(character.vars.class)
		if classTable and classTable.isBioresonant then
			return true
		end
	end

	return false
end

function meta:IsStaff()
	return self:IsAdmin() || self:IsUserGroup("operator") || self:IsUserGroup("moderator") || self:IsUserGroup("gamemaster")
end
