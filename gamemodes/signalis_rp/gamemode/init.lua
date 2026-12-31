
AddCSLuaFile("cl_init.lua")
DeriveGamemode("signalis_rp_helix")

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

