
ITEM.name = "Gas bottle"
ITEM.model = Model("models/signalis_rp/gas_tank.mdl")
ITEM.description = "A steel bottle of pressurised fuel gas for the facility's gas reactor. Keep it away from fire and gunshots."
ITEM.skin = 0

ITEM.width = 2
ITEM.height = 3

ITEM.weight = 8

ITEM.startGas = 100

local PLACE_DISTANCE = 96

ITEM.functions.Place = {
	name = "Set down",
	icon = "icon16/arrow_down.png",
	OnRun = function(item)
		local client = item.player
		local trace = util.TraceLine({
			start = client:EyePos(),
			endpos = client:EyePos() + client:GetAimVector() * PLACE_DISTANCE,
			filter = client
		})

		local tank = ents.Create("ix_gas_tank")
		tank.savedModel = item.model
		tank:SetAngles(Angle(0, client:EyeAngles().y + 180, 0))
		tank:SetPos(trace.HitPos)
		tank:Spawn()
		tank:SetPos(trace.HitPos + trace.HitNormal * (trace.HitNormal.z > 0.7 and 1 or tank:OBBMaxs().x + 1))
		tank:SetGas(item:GetGas())
		tank:SetLabel(ix.plugin.Get("electrical_department"):GetNewName(tank))

		return true
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and IsValid(item.player) and hook.Run("CanPlayerDropItem", item.player, item) != false
	end
}
