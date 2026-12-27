
local meta = FindMetaTable("Player")

function meta:IsFemale()
	local character = self:GetCharacter()

	if character then
		local class = ix.class.GetClass(character.vars.class)

		if self:IsReplika() then
			-- the imperial one too
			return !string.find(character.vars.class, "adlr", 1, true)
		end

		if class then
			for k,v in pairs(class.models) do
				if v.mdl == self:GetModel() then
					if v.gender then
						return v.gender == "female"
					end
					break
				end
			end
		end
	end

	return false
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
