
AddCSLuaFile("cl_init.lua")
DeriveGamemode("signalis_rp_helix")

function GM:GetGameDescription()
	return "Signalis RP"
end

function GM:PlayerFootstep(ply, pos, foot, sound, volume, filter)
    return true
end

