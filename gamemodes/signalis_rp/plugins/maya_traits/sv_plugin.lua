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

util.AddNetworkString("ixTraitEditor")

ix.log.AddType("traitsEdited", function(client, name, traits)
	return string.format("%s changed the traits of %s to: %s", client:Name(), name, traits != "" and traits or "none")
end)

-- Other clients don't know someone's traits, so they are sent along
function PLUGIN:OpenTraitEditor(client, target)
	local traits = {}

	for _, traitID in ipairs(target:GetTraits()) do
		if SH_TRAITS[traitID] then
			traits[#traits + 1] = traitID
		end
	end

	-- only what was opened for them can be saved
	client.ixEditedTraits = target

	net.Start("ixTraitEditor")
		net.WriteString(target:GetName())
		net.WriteTable(traits, true)
	net.Send(client)
end

net.Receive("ixTraitEditor", function(length, client)
	local target = client.ixEditedTraits
	if !target then return end

	client.ixEditedTraits = nil

	-- they could have left while it was open
	if ix.char.loaded[target:GetID()] != target then
		client:NotifyLocalized("charNoExist")
		return
	end

	local traits, names = {}, {}

	for _, traitID in ipairs(net.ReadTable(true)) do
		if !SH_TRAITS[traitID] or table.HasValue(traits, traitID) then continue end

		for _, other in ipairs(traits) do
			if PLUGIN:DoTraitsConflict(traitID, other) then
				client:NotifyLocalized("traitsConflict", SH_TRAITS[other].name, SH_TRAITS[traitID].name)
				return
			end
		end

		traits[#traits + 1] = traitID
		names[#names + 1] = SH_TRAITS[traitID].name
	end

	target:SetTraits(traits)

	client:NotifyLocalized("traitsSaved", target:GetName())
	ix.log.Add(client, "traitsEdited", target:GetName(), table.concat(names, ", "))
end)

function PLUGIN:PlayerLoadedCharacter(client)
	client.traitNextCough = nil
	client.traitNextEpisode = nil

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

	if dmginfo:IsDamageType(DMG_BULLET) or dmginfo:IsDamageType(DMG_BUCKSHOT) or dmginfo:IsDamageType(DMG_SNIPER) then
		mul = mul * entity:GetTraitMultiplier("bullet")
	end

	if mul != 1 then
		dmginfo:ScaleDamage(mul)
	end
end

local TELEPATHY = {t = true, tbr = true, tpm = true, tpmit = true}

-- Helix runs this twice for typed messages, only the one that really sends has the receivers
function PLUGIN:PlayerMessageSend(speaker, chatType, text, anonymous, receivers)
	if !receivers or !TELEPATHY[chatType] or !IsValid(speaker) or !speaker.GiveHealthStatus then return end
	if !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

	local chance = speaker:GetTraitField("telepathy_pain")

	if chance and math.random(1, chance) == 1 then
		speaker:GiveHealthStatus("pain", 120, nil, nil, {"traitsReasonTelepathy"})
	end
end

-- coughs and episodes, both come from the healing system
timer.Create("TraitsEpisodes", 5, 0, function()
	if !KAHS_Cough or !ix.config.Get("AdvancedHealingSystemEnabled", true) then return end

	for _, v in ipairs(player.GetAll()) do
		if !v:Alive() or v.kahsDowned or v:GetMoveType() == MOVETYPE_NOCLIP then continue end

		local cough = v:GetTraitField("cough")

		if cough then
			if v.traitNextCough and v.traitNextCough < CurTime() then
				KAHS_Cough(v)
				v.traitNextCough = nil
			end

			v.traitNextCough = v.traitNextCough or CurTime() + math.random(cough[1], cough[2])
		end

		local episode = v:GetTraitField("episodes")

		if episode then
			if v.traitNextEpisode and v.traitNextEpisode < CurTime() then
				v:GiveHealthStatus(episode.status, episode.time, nil, nil, {"traitsReasonEpisode"})
				v.traitNextEpisode = nil
			end

			v.traitNextEpisode = v.traitNextEpisode or CurTime() + math.random(episode.min, episode.max)
		end
	end
end)
