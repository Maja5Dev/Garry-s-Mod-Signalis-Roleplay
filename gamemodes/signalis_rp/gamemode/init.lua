
AddCSLuaFile("cl_init.lua")
DeriveGamemode("signalis_rp_helix")

-- Players download these from the workshop when they join
resource.AddWorkshop("3689040480") -- Signalis Gamemode Server Content
resource.AddWorkshop("3689042598") -- Signalis Gamemode Playermodels
resource.AddWorkshop("3866130978") -- [ARC9] Maya's Universal Signalis Weapon Pack
resource.AddWorkshop("3867293400") -- [DrGBase] Signalis Corrupted Replika NPCs

-- Enhanced PlayerModel Selector forces the model picked in its menu over the one of the character. This has to be here and not in
-- the schema, that only loads after the addon has replaced SetModel in Initialize
hook.Remove("Initialize", "lf_playermodel_force_hook2")
hook.Remove("PlayerSpawn", "lf_playermodel_force_hook1")

function GM:GetGameDescription()
	return "Signalis RP"
end

function GM:PlayerFootstep(ply, pos, foot, sound, volume, filter)
    return true
end

