
ITEM.name = "Fire extinguisher"
ITEM.model = Model("models/signalis_rp/fire_extinguisher.mdl")
ITEM.description = "A red fire extinguisher. Point it at the base of the fire."
ITEM.skin = 0

ITEM.width = 1
ITEM.height = 2

ITEM.weight = 3

-- how many times it can be used before it's empty
ITEM.maxCharges = 5

local RANGE = 160
local RADIUS = 110

function ITEM:GetDescription()
	return self.description .. "\nCharges left: " .. self:GetData("charges", self.maxCharges)
end

ITEM.functions.Spray = {
	icon = "icon16/weather_clouds.png",
	OnRun = function(item)
		local client = item.player

		if (client.ixNextExtinguish or 0) > CurTime() then
			return false
		end

		client.ixNextExtinguish = CurTime() + 1.5

		-- whatever is burning in front of them, stopping at walls
		local trace = util.TraceLine({
			start = client:GetShootPos(),
			endpos = client:GetShootPos() + client:GetAimVector() * RANGE,
			filter = client
		})

		for _, entity in ipairs(ents.FindInSphere(trace.HitPos, RADIUS)) do
			if entity:GetClass() == "env_fire" then
				entity:Fire("Extinguish", "0")
			elseif entity:IsOnFire() then
				entity:Extinguish()
			end
		end

		-- so they can put themselves out too
		if client:IsOnFire() then
			client:Extinguish()
		end

		client:EmitSound("player/sprayer.wav", 70, 80)
		item:SetData("charges", item:GetData("charges", item.maxCharges) - 1)

		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and item:GetData("charges", item.maxCharges) > 0
	end
}
