
local PLUGIN = PLUGIN

PLUGIN.name = "Weapon Proficiency Effects"
PLUGIN.author = "Maya"
PLUGIN.description = "Adds weapon proficiency effects like higher recoil and spread for certain replikas with low proficiency."
PLUGIN.license = [[meow]]

ix.config.Add("weaponProficiencyEffectsSystemEnabled", true, "Enable the weapon proficiency effects system", nil, {
	category = "Weapon Proficiency Effects"
})

if SERVER then
	util.AddNetworkString("updatepweaponinfo")

	-- the big rifle knocks back, or even over, everyone who can't handle it
	local function KnockBack(ply)
		local character = ply:GetCharacter()
		if !character then return end

		local attrib = character:GetAttribute("weapon", 0)

		local aimAngles = ply:EyeAngles()
		aimAngles.p = 10

		local direction = aimAngles:Forward()

		if (attrib == 0 or character.vars.class == "replika_klbr") and character.vars.class != "replika_arar" then
			local vel = -500
			if !ply:IsOnGround() then
				vel = -150
			end
			ply:SetVelocity(direction * vel)
			ply:SetRagdolled(true, 15)

		elseif attrib == 1 then
			local vel = -350
			if !ply:IsOnGround() then
				vel = -100
			end
			ply:SetVelocity(direction * vel)

		elseif attrib == 2 and character.vars.class == "replika_arar" then
			local vel = -200
			if !ply:IsOnGround() then
				vel = -70
			end
			ply:SetVelocity(direction * vel)
		end
	end

	hook.Add("PostEntityFireBullets", "WeaponProficiencyEffects_PlayerSwitchWeapon", function(ply, data)
		if !ix.config.Get("weaponProficiencyEffectsSystemEnabled", true) then return end

		if ply:IsPlayer() then
			local weapon = ply:GetActiveWeapon()

			if IsValid(weapon) and weapon:GetClass() == "kanade_tfa_signalis_bw5" then
				KnockBack(ply)
			end
		end
	end)

	function PLUGIN:KnockBackARC9(ply)
		-- ragdolling takes the weapons away, ARC9 has to finish the shot first
		timer.Simple(0, function()
			if IsValid(ply) and ply:Alive() and !IsValid(ply.ixRagdoll) then
				KnockBack(ply)
			end
		end)
	end

	hook.Add("PlayerSwitchWeapon", "WeaponProficiencyEffects_PlayerSwitchWeapon", function(ply, oldWeapon, newWeapon)
		if !ix.config.Get("weaponProficiencyEffectsSystemEnabled", true) then return end

		if newWeapon.SetStatRawL and !newWeapon.DidWeaponProficiencyCheck then
			newWeapon.DidWeaponProficiencyCheck = true

			local character = ply:GetCharacter()
			local newKickUp = newWeapon.Primary.KickUp
			local newSpread = newWeapon.Primary.Spread

			if ix.attributes.list["weapon"] and character then
				newKickUp = ix.attributes.list["weapon"].CalculateRecoil(character, newKickUp)
				newSpread = ix.attributes.list["weapon"].CalculateSpread(character, newSpread)

				timer.Simple(0.1, function()
					if IsValid(ply) and IsValid(newWeapon) then
						newWeapon.Primary.KickUp = newKickUp
						newWeapon:SetStatRawL("Primary.KickUp", newKickUp)

						newWeapon.Primary.Spread = newSpread
						newWeapon:SetStatRawL("Primary.Spread", newSpread)
	
						net.Start("updatepweaponinfo")
						net.WriteString(newWeapon:GetClass())
						net.WriteFloat(newKickUp)
						net.WriteFloat(newSpread)
						net.Send(ply)
					end
				end)
			end
		end
	end)
end

if CLIENT then
	net.Receive("updatepweaponinfo", function()
		local readWeaponClass = net.ReadString()
		local readKickUp = net.ReadFloat()
		local readSpread = net.ReadFloat()
		local weapon = LocalPlayer():GetWeapon(readWeaponClass)

		if IsValid(weapon) and isnumber(readKickUp) and isnumber(readSpread) then
			if weapon.SetStatRawL then
				local newKickUp = math.Round(readKickUp, 2)
				local newSpread = math.Round(readSpread, 4)

				weapon.Primary.KickUp = newKickUp
				weapon:SetStatRawL("Primary.KickUp", newKickUp)

				weapon.Primary.Spread = newSpread
				weapon:SetStatRawL("Primary.Spread", newSpread)
			end
		end
	end)
end

-- ARC9
-- done when shooting instead of changing the stats, so it also counts for what attachments, moving and hipfire add.
-- Always uses the current character and level, nothing has to be sent to the client

local ARC9_KNOCKBACK_WEAPONS = {
	["arc9_uplp_signalis_nitrorifle"] = true
}

-- how long these take depends on other stats, slowing down only the animation would look wrong
local ARC9_IGNORED_ANIMATIONS = {"sights", "sprint", "trigger", "bash", "backstab", "impact"}

-- returns nothing if proficiency doesn't matter for whoever holds the weapon
local function GetProficiency(weapon)
	if !ix.config.Get("weaponProficiencyEffectsSystemEnabled", true) then return end

	local owner = weapon:GetOwner()
	if !IsValid(owner) or !owner:IsPlayer() then return end

	-- the attributes of others aren't known here
	if CLIENT and owner != LocalPlayer() then return end

	local character = owner:GetCharacter()
	local attribute = ix.attributes.list["weapon"]

	if character and attribute then
		return attribute, character, owner
	end
end

function PLUGIN:InitPostEntity()
	local base = weapons.GetStored("arc9_base")
	if !base or base.ixProficiency or !base.DoProjectileAttack or !base.ApplyRecoil then return end

	base.ixProficiency = true

	local doProjectileAttack = base.DoProjectileAttack
	local applyRecoil = base.ApplyRecoil

	function base:DoProjectileAttack(pos, ang, spread, ...)
		local attribute, character, owner = GetProficiency(self)

		if attribute then
			spread = attribute.CalculateSpread(character, spread)

			if SERVER and ARC9_KNOCKBACK_WEAPONS[self:GetClass()] then
				PLUGIN:KnockBackARC9(owner)
			end
		end

		return doProjectileAttack(self, pos, ang, spread, ...)
	end

	function base:ApplyRecoil(...)
		applyRecoil(self, ...)

		local attribute, character = GetProficiency(self)

		if attribute then
			self:SetRecoilUp(attribute.CalculateRecoil(character, self:GetRecoilUp()))
			self:SetRecoilSide(attribute.CalculateRecoil(character, self:GetRecoilSide()))
		end
	end
end

-- reloading, drawing, holstering, cycling, fixing jams. The sounds and the ammo follow the animation
hook.Add("ARC9_Hook_TranslateAnimSpeed", "WeaponProficiencyEffects_ARC9", function(weapon, data)
	if !istable(data) or !isstring(data.anim) then return end

	for _, name in ipairs(ARC9_IGNORED_ANIMATIONS) do
		if string.find(data.anim, name, 1, true) then return end
	end

	local attribute, character = GetProficiency(weapon)

	if attribute then
		data.Mult = attribute.CalculateAnimTime(character, data.anim, data.Mult or data.mult or 1)

		return data
	end
end)
