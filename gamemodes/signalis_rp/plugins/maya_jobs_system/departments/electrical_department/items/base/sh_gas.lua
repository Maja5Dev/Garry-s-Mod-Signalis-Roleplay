
ITEM.name = "Gas Base"
ITEM.model = "models/signalis_rp/gas_tank.mdl"
ITEM.width = 1
ITEM.height = 2
ITEM.category = "Technical"
ITEM.description = "Base gas item"

ITEM.gasCapacity = 1 -- in full bottles, like everything about gas
ITEM.startGas = 0 -- percent in a new one
ITEM.filledName = nil -- what it's called while there is gas in it

local POUR_SOUND = "eternalis/environment/mechanics/metal/unhook.wav"

-- Percent
function ITEM:GetGas()
	return self:GetData("gas", self.startGas)
end

function ITEM:GetGasAmount()
	return self:GetGas() / 100 * self.gasCapacity
end

function ITEM:GetGasRoom()
	return self.gasCapacity - self:GetGasAmount()
end

-- Negative amounts take gas out. Rounded, so nothing too small to see stays behind.
function ITEM:AddGas(amount)
	self:SetData("gas", math.Clamp(math.Round(self:GetGas() + amount / self.gasCapacity * 100, 3), 0, 100))
end

function ITEM:GetName()
	local name = self.filledName and self:GetGas() > 0 and self.filledName or self.name

	return CLIENT and L(name) or name
end

function ITEM:GetDescription()
	return self.description .. "\nGas left: " .. math.ceil(self:GetGas()) .. "%"
end

-- Drag one onto another in the inventory to pour the gas over
ITEM.functions.combine = {
	OnRun = function(item, data)
		local source = ix.item.instances[data[1]]
		local inventory = ix.item.inventories[source.invID]

		-- the client sends the ID, so it could be anyone's, or one that lies on the ground somewhere
		if (source.invID == 0 or !inventory or !inventory:OnCheckAccess(item.player)) then
			return false
		end

		local amount = math.min(source:GetGasAmount(), item:GetGasRoom())

		source:AddGas(-amount)
		item:AddGas(amount)
		item.player:EmitSound(POUR_SOUND, 60)

		return false
	end,
	OnCanRun = function(item, data)
		local source = data and ix.item.instances[data[1]]

		return !IsValid(item.entity) and source != nil and source != item and source.base == "base_gas"
			and source:GetGas() > 0 and item:GetGas() < 100
	end
}

-- Shot while it was lying on the ground
function ITEM:OnDestroyed(entity)
	local position = entity:WorldSpaceCenter()
	local amount = self:GetGasAmount()
	local attacker = entity.ixDamageInfo and entity.ixDamageInfo[1]

	if (amount <= 0) then return end

	timer.Simple(0.1, function()
		ix.plugin.Get("electrical_department"):ExplodeGas(position, amount, nil, attacker)
	end)
end
