
ITEM.name = "Gas bottle"
ITEM.model = Model("models/signalis_rp/gas_tank.mdl")
ITEM.description = "A steel bottle of pressurised fuel gas for the facility's gas reactor. Keep it away from fire and gunshots."
ITEM.skin = 0

ITEM.width = 2
ITEM.height = 3

ITEM.weight = 8

local PLACE_DISTANCE = 96

function ITEM:GetDescription()
	return self.description .. "\nGas left: " .. math.ceil(self:GetData("gas", 100)) .. "%"
end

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
		tank:SetGas(item:GetData("gas", 100))
		tank:SetLabel(ix.plugin.Get("electrical_department"):GetNewName(tank))

		return true
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and IsValid(item.player) and hook.Run("CanPlayerDropItem", item.player, item) != false
	end
}

-- Shot while it was lying on the ground
function ITEM:OnDestroyed(entity)
	local position = entity:WorldSpaceCenter()
	local amount = self:GetData("gas", 100) / 100
	local attacker = entity.ixDamageInfo and entity.ixDamageInfo[1]

	timer.Simple(0.1, function()
		ix.plugin.Get("electrical_department"):ExplodeGas(position, amount, nil, attacker)
	end)
end
