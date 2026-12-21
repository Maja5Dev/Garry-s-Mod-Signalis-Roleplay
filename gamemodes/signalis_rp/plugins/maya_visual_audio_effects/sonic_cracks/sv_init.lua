
	util.AddNetworkString("soniccracks")
	util.AddNetworkString("soniccracks_dist")

	Ammotype = {}
	Ammotype["Pistol"] = "sonic_Crack.Light"
	Ammotype["357"] = "sonic_Crack.Light"
	Ammotype["SMG1"] = "sonic_Crack.Medium"
	Ammotype["Buckshot"] = "sonic_Crack.Medium"
	Ammotype["AR2"] = "sonic_Crack.Heavy"
	Ammotype["HelicopterGun"] = "sonic_Crack.Heavy"
	Ammotype["SniperRound"] = "sonic_Crack.Heavy"
	Ammotype["SniperPenetratedRound"] = "sonic_Crack.Heavy"
	Ammotype["AirboatGun"] = "sonic_Crack.Heavy"
	Ammotype["StriderMinigun"] = "sonic_Crack.Heavy"

	local range_Theshold = 256

	function GetTrace_sv(ent)
		if !IsValid(ent) then return end

		local Trace
		local BIGNUMBER = 1000000

		if ent:IsNPC() or ent:IsPlayer() then
			Trace = util.TraceLine({
				start = ent:GetShootPos(),
				endpos = ent:GetAimVector() * BIGNUMBER,
				filter = ent,
				mask = 33579137
			})

		else
			Trace = util.TraceLine({
				start = ent:GetPos(),
				endpos = ent:GetAngles():Forward() * BIGNUMBER,
				filter = ent,
				mask = 33579137
			})
		end

		return Trace

	end

	function InRange_sv(ent, ply)
		local Trace = GetTrace_sv(ent)
		local DistanceFromLine = util.DistanceToLine(Trace.StartPos, Trace.HitPos, ply:GetShootPos())
		local DistanceFromEnt = ply:GetPos():Distance(ent:GetPos())

		if (DistanceFromLine <= range_Theshold) then
			if (ply != ent) then
				if (DistanceFromEnt >= range_Theshold) then
					return true
				end
			end
		else
			return false
		end
	end

	function IsNotBehindWall_sv(ent, ply)
		local Trace
		if ent:IsNPC() or ent:IsPlayer() then
			Trace = util.TraceLine({
				start = ent:GetShootPos(),
				endpos = ply:GetShootPos(),
				filter = ent,
				mask = 16395
			})

		else
			Trace = util.TraceLine({
				start = ent:GetPos(),
				endpos = ply:GetShootPos(),
				filter = ent,
				mask = 16395
			})
		end

		return (Trace.Fraction == 1)
	end

	function Talk_sv(ent, data)
		if !(ix.config.Get("sonicCracksEnabled", true)) then return end

		for k, v in pairs(player.GetAll()) do
			local Trace = GetTrace_sv(ent)
			local DistanceFromLine, LinePos = util.DistanceToLine(Trace.StartPos, Trace.HitPos, v:GetShootPos())
			local bulletCrack

			for k, v in pairs(Ammotype) do
				if (data.AmmoType == k) then
					bulletCrack = v
				else
					bulletCrack = "sonic_Crack.Light"
				end
			end

			for i = 1, data.Num do
				if InRange_sv(ent, v) then
					net.Start("soniccracks")
						if (IsNotBehindWall_sv(ent, v)) then
							net.WriteString(bulletCrack)
							net.WriteVector(LinePos)
							--v:ViewPunch(Angle(math.random(-0.1, 0.1), math.random(-0.1, 0.1), math.random(-0.1, 0.1)))
						else
							net.WriteString(bulletCrack)
							net.WriteVector(LinePos)
						end
					net.Send(v)

				elseif not InRange_sv(ent, v) then
					if (DistanceFromLine >= range_Theshold) then
						if (v != ent) then
							net.Start("soniccracks_dist")
								net.WriteString("sonic_Crack.Distant")
								net.WriteVector(LinePos)
							net.Send(v)
						end
					end
				end
			end
		end
	end
	hook.Add("EntityFireBullets", "sc.FireBullets", Talk_sv)

