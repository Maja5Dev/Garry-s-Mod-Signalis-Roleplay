
function Schema:LoadData()
	self:LoadRationDispensers()
	self:LoadVendingMachines()
	self:LoadForceFields()
end

function Schema:SaveData()
	self:SaveRationDispensers()
	self:SaveVendingMachines()
	self:SaveForceFields()
end

function Schema:PlayerUse(client, entity)
	if (IsValid(client.ixScanner)) then
		return false
	end

	if ((client:Team() == FACTION_ADMIN) and entity:IsDoor() and IsValid(entity.ixLock) and client:KeyDown(IN_SPEED)) then
		entity.ixLock:Toggle(client)
		return false
	end

	if (!client:IsRestricted() and entity:IsPlayer() and entity:IsRestricted() and !entity:GetNetVar("untying")) then
		entity:SetAction("@beingUntied", 5)
		entity:SetNetVar("untying", true)

		client:SetAction("@unTying", 5)

		client:DoStaredAction(entity, function()
			entity:SetRestricted(false)
			entity:SetNetVar("untying")
		end, 5, function()
			if (IsValid(entity)) then
				entity:SetNetVar("untying")
				entity:SetAction()
			end

			if (IsValid(client)) then
				client:SetAction()
			end
		end)
	end
end

function Schema:GetFallDamage(client, speed)
	-- how much damage the class takes is handled in EntityTakeDamage, like all of the other physical damage
	return (speed - 480) * 0.4
end

function Schema:PlayerLoadout(client)
	client:SetNetVar("restricted")
end

function Schema:PrePlayerLoadedCharacter(client, character, oldCharacter)
	if (IsValid(client.ixScanner)) then
		client.ixScanner:Remove()
	end
end

function Schema:CharacterVarChanged(character, key, oldValue, value)
	local client = character:GetPlayer()
	if (key == "name") then
		local factionTable = ix.faction.Get(client:Team())

		if (factionTable.OnNameChanged) then
			factionTable:OnNameChanged(client, oldValue, value)
		end
	end
end

function Schema:PlayerNoClip(client)
end

-- Respawning strips all of the ammo, so it's remembered here and given back in PostPlayerLoadout
function Schema:PlayerDeath(client)
	local character = client:GetCharacter()
	if !character or !ix.config.Get("keepAmmoOnDeath", true) then return end

	client.ixDeathAmmo = {
		character = character:GetID(),
		ammo = client:GetAmmo()
	}
end

function Schema:PostPlayerLoadout(client)
	local saved = client.ixDeathAmmo
	if !saved then return end

	client.ixDeathAmmo = nil

	-- they could have switched to a different character while dead
	if client:GetCharacter():GetID() != saved.character then return end

	-- a moment later, because equipped weapons change the ammo while they are being given
	timer.Simple(0, function()
		if !IsValid(client) or !client:GetCharacter() or client:GetCharacter():GetID() != saved.character then return end

		for id, amount in pairs(saved.ammo) do
			client:SetAmmo(amount, id)
		end
	end)
end

function Schema:EntityTakeDamage(entity, dmgInfo)
    if IsValid(entity) and entity:IsPlayer() then

		-- fire hurts several times a second, one scream every few seconds is enough
		if dmgInfo:IsDamageType(DMG_BURN) then
			if (entity.ixNextBurnPain or 0) > CurTime() then
				entity.ixNextPain = math.max(entity.ixNextPain or 0, CurTime() + 0.1)
			else
				entity.ixNextBurnPain = CurTime() + 3
			end
		end

		local dmg_type = dmgInfo:GetDamageType()
		-- only apply the damage multiplier to physical attacks
		if dmg_type == DMG_CRUSH or dmg_type == DMG_FALL or dmg_type == DMG_CLUB or dmg_type == DMG_SLASH or dmg_type == DMG_CRUSH or dmg_type == DMG_PHYSGUN then
			local dmg_mul = 1
			local character = entity:GetCharacter()
			if character then
				local class = ix.class.GetClass(entity:GetCharacter().vars.class)
				if class and class.physical_damage_taken then
					dmg_mul = dmg_mul * class.physical_damage_taken
				end
			end

			dmgInfo:ScaleDamage(dmg_mul)
		end
    end
end

function Schema:OnNPCKilled(npc, attacker, inflictor)
	if (IsValid(npc.ixPlayer)) then
		hook.Run("PlayerDeath", npc.ixPlayer, inflictor, attacker)
	end
end

-- Helix only formats ic, whispers and yells by itself.
function Schema:CanAutoFormatMessage(client, chatType, message)
	if (chatType == "scream") then
		return true
	end
end

function Schema:PlayerMessageSend(speaker, chatType, text, anonymous, receivers, rawText)
	if (chatType == "ic" or chatType == "w" or chatType == "y" or chatType == "scream" or chatType == "dispatch") then
		local class = self.voices.GetClass(speaker)

		for k, v in ipairs(class) do
			local info = self.voices.Get(v, rawText)

			if (info) then
				local volume = 80

				if (chatType == "w") then
					volume = 60
				elseif (chatType == "y" or chatType == "scream") then
					volume = 150
				end

				if (info.sound) then
					if (info.global) then
						netstream.Start(nil, "PlaySound", info.sound)
					else
						local sounds = {info.sound}

						ix.util.EmitQueuedSounds(speaker, sounds, nil, nil, volume)
					end
				end

				return info.text
			end
		end
	end
end

function Schema:CanPlayerJoinClass(client, class, info)
	if (client:IsRestricted()) then
		client:Notify("You cannot change classes when you are restrained!")

		return false
	end
end

function Schema:PlayerSpawnObject(client)
	if client:IsRestricted() then
		return false
	end
end

function Schema:PlayerSpray(client)
	return true
end

-- What the models from before the Maya ones turn into on characters that still have them
local OLD_MODELS = {
	["models/citric/signalis_adlr/adler_pm.mdl"] = "adlr",
	["models/citric/signalis_ariane/ariane_pm.mdl"] = "gestalt_f",
	["models/citric/signalis_fklr/falke_pm.mdl"] = "fklr",
	["models/citric/signalis_lstr/elster_pm.mdl"] = "lstr",
	["models/citric/signalis_stcr/stcr_pm.mdl"] = "stcr",
	["models/voxaid/alina/alina_pm.mdl"] = "alina",
	["models/voxaid/arav2/arav2_pm.mdl"] = "arar",
	["models/voxaid/isa/isa_pm.mdl"] = "isa",
	["models/voxaid/signalis_arar/arar_pm.mdl"] = "arar",
	["models/voxaid/signalis_eule/eule_pm.mdl"] = "eulr",
	["models/voxaid/signalis_habr/habr_pm.mdl"] = "habr",
	["models/voxaid/signalis_kolibri/kolibri_pm.mdl"] = "klbr",
	["models/voxaid/signalis_mynah/mynah_pm.mdl"] = "mnhr",
	["models/voxaid/signalis_star/star_pm.mdl"] = "star",
	["models/replika/bbls_alkr/alkr_pm.mdl"] = "alkr",
	["models/bbls_mnhr/mynah_pm.mdl"] = "mnhr",
	["models/krizhovnik/kncr2.mdl"] = "kncr",
	["models/babylon/habs/abtr/abtr.mdl"] = "abtr",
	["models/babylon/habs/sglr/sglr.mdl"] = "sglr",
	["models/babylon/habs/tubr/tubr.mdl"] = "tubr",
	["models/babylon/habs/wren/wren.mdl"] = "wrnr",
	["models/atukanuva/sptr/sptr_pm.mdl"] = "sptr",
	["models/female/f_geshtalt.mdl"] = "gestalt_f",
	["models/male/m_geshtalt.mdl"] = "gestalt_m",
	["models/eft/cultists/cultist_warrior_pm.mdl"] = "choir_cultist_m"
}

-- the same models were used for something else by these
local OLD_CLASS_MODELS = {
	gestalt = {["models/citric/signalis_adlr/adler_pm.mdl"] = "gestalt_m"},
	gestalt_imperial = {["models/voxaid/isa/isa_pm.mdl"] = "imp_gestalt_f"}
}

-- Returns the new model, and the bodygroups for it if the old ones don't fit
local function GetNewModel(model, classID)
	model = model:lower()

	-- only the folder has another name
	if (model:StartWith("models/rotfront/")) then
		return "models/maya/" .. model:sub(#"models/rotfront/" + 1)
	end

	-- the painted test copies, all the models are painted now
	if (model:StartWith("models/maya/paint_")) then
		return "models/maya/" .. model:sub(#"models/maya/paint_" + 1)
	end

	local name = OLD_CLASS_MODELS[classID] and OLD_CLASS_MODELS[classID][model] or OLD_MODELS[model]
	if (!name) then return end

	local path = "models/maya/" .. name .. ".mdl"
	local class = ix.class.GetClass(classID)

	for _, v in ipairs(class and class.models or {}) do
		if (v.mdl == path) then
			return path, table.Copy(v.bodygroups)
		end
	end

	return path, {}
end

-- When models get new hairs before others, the ones after them have other numbers. Every entry is one such change, and has
-- where the new ones start and how many there are
local NEW_HAIRS = {
	-- a hair between the normal one and the first longer one, and more for FKLR
	{
		abtr = {1, 1},
		adlr = {1, 1},
		arar = {1, 1},
		eulr = {1, 1},
		fklr = {1, 12},
		habr = {1, 1},
		klbr = {1, 1},
		kncr = {1, 1},
		lstr = {1, 1},
		orlr = {2, 1},
		sglr = {1, 1},
		sptr = {2, 1},
		star = {1, 1},
		stcr = {1, 1},
		tubr = {1, 1},
		wrnr = {1, 1}
	},
	-- tied back and sharp hairs, only none is after them
	{
		abtr = {6, 9},
		adlr = {6, 9},
		alkr = {1, 9},
		arar = {6, 9},
		eulr = {6, 9},
		fklr = {13, 9},
		gestalt_civilian_f = {57, 8},
		gestalt_civilian_m = {57, 8},
		gestalt_f = {57, 8},
		gestalt_m = {57, 8},
		gestalt_mechanic_f = {57, 8},
		gestalt_officer_f = {57, 8},
		gestalt_officer_m = {57, 8},
		gestalt_worker_f = {57, 8},
		gestalt_worker_m = {57, 8},
		habr = {6, 9},
		imp_civilian_f = {57, 8},
		imp_civilian_m = {57, 8},
		imp_gestalt_f = {57, 8},
		imp_gestalt_m = {57, 8},
		imp_officer_f = {57, 8},
		imp_officer_m = {57, 8},
		imp_soldier_f = {57, 8},
		imp_soldier_m = {57, 8},
		imp_worker_f = {57, 8},
		imp_worker_m = {57, 8},
		klbr = {6, 9},
		kncr = {6, 9},
		lstr = {6, 9},
		orlr = {7, 9},
		sglr = {6, 9},
		soldier = {57, 8},
		sptr = {7, 9},
		star = {6, 9},
		stcr = {6, 9},
		tubr = {6, 9},
		wrnr = {6, 9}
	}
}

local HAIR_VERSION = #NEW_HAIRS

local function MoveHair(model, groups, version)
	if (!istable(groups)) then return end

	local hair = tonumber(groups[1] or groups["1"])
	if (!hair) then return end

	local name = model:lower():match("^models/maya/([%w_]+)%.mdl$") or ""
	local newHair = hair

	for i = version + 1, HAIR_VERSION do
		local new = NEW_HAIRS[i][name]

		if (new and newHair >= new[1]) then
			newHair = newHair + new[2]
		end
	end

	if (newHair == hair) then return end

	groups = table.Copy(groups)
	groups["1"] = nil
	groups[1] = newHair

	return groups
end

local function UpdateHairs(character)
	local version = character:GetData("hairVersion", 0)
	if (version >= HAIR_VERSION) then return end

	local groups = MoveHair(character:GetModel(), character:GetData("groups"), version)

	if (groups) then
		character:SetData("groups", groups, true)
	end

	-- the look below an outfit that replaces the model
	for key, value in pairs(table.Copy(character:GetData())) do
		if (!isstring(key) or !key:StartWith("oldModel") or !isstring(value)) then continue end

		local oldKey = "oldGroups" .. key:sub(#"oldModel" + 1)
		groups = MoveHair(value, character:GetData(oldKey), version)

		if (groups) then
			character:SetData(oldKey, groups, true)
		end
	end

	character:SetData("hairVersion", HAIR_VERSION, true)
end

-- new characters already pick from the new hairs
function Schema:OnCharacterCreated(client, character)
	character:SetData("hairVersion", HAIR_VERSION, true)
end

function Schema:CharacterRestored(character)
	local classID = character.vars.class
	local model, groups = GetNewModel(character:GetModel(), classID)

	if (model) then
		character.vars.model = model

		if (groups) then
			character:SetData("groups", groups, true)
			character:SetData("skin", 0, true)
		end
	end

	-- what they looked like before putting on an outfit that replaces the model
	for key, value in pairs(table.Copy(character:GetData())) do
		if (!isstring(key) or !key:StartWith("oldModel") or !isstring(value)) then continue end

		local category = key:sub(#"oldModel" + 1)
		model, groups = GetNewModel(value, classID)

		if (model) then
			character:SetData(key, model, true)

			if (groups) then
				character:SetData("oldGroups" .. category, groups, true)
				character:SetData("oldSkin" .. category, nil, true)
			end
		end
	end

	UpdateHairs(character)
end
