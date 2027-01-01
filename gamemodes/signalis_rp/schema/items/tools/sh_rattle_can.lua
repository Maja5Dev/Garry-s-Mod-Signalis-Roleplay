
ITEM.name = "Rattle can"
ITEM.model = Model("models/signalis_rp/metal_can.mdl")
ITEM.description = "A taped up can full of gravel. Throw it, and everyone will look the other way."
ITEM.skin = 0

ITEM.weight = 0.2

local THROW_SPEED = 750
local MAX_IMPACTS = 5

ITEM.functions.Throw = {
	icon = "icon16/arrow_up.png",
	OnRun = function(item)
		local client = item.player
		local start, aim = client:GetShootPos(), client:GetAimVector()
		local entity, fault = item:Transfer(nil, nil, nil, client)

		if !entity or !IsValid(entity) then
			client:NotifyLocalized(fault or "unknownError")
			return false
		end

		-- not through the wall they're standing at
		local trace = util.TraceHull({
			start = start,
			endpos = start + aim * 30,
			mins = Vector(-4, -4, -4),
			maxs = Vector(4, 4, 4),
			filter = {client, entity}
		})

		entity:SetPos(trace.HitPos)

		local physics = entity:GetPhysicsObject()

		if IsValid(physics) then
			physics:EnableMotion(true)
			physics:Wake()
			physics:SetVelocity(client:GetVelocity() + aim * THROW_SPEED)
			physics:AddAngleVelocity(VectorRand() * 300)
		end

		local impacts, nextImpact = 0, 0

		entity:AddCallback("PhysicsCollide", function(can, data)
			if impacts >= MAX_IMPACTS or nextImpact > CurTime() or data.Speed < 80 then return end

			impacts = impacts + 1
			nextImpact = CurTime() + 0.12
			can:EmitSound("physics/metal/metal_canister_impact_hard" .. math.random(1, 3) .. ".wav", 90 - impacts * 4, math.random(105, 120))
		end)

		client:EmitSound("weapons/iceaxe/iceaxe_swing1.wav", 60)

		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and IsValid(item.player) and hook.Run("CanPlayerDropItem", item.player, item) != false
	end
}
