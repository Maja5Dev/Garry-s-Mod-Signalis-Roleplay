
ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Gas Bottle"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.bGasTank = true
ENT.bMovable = true
ENT.phrase = "powerGasTank"
ENT.modelConfig = "electricalGasTankModel"
ENT.capacity = 1 -- everything about gas is counted in full bottles
ENT.toughness = 1 -- how many times the damage of a bottle it takes
ENT.mass = 25

ENT.Variables = {
	{"Float", "Gas", 100}, -- percent
	{"Float", "Condition", 100},
	{"Bool", "Connected", false},
	{"Bool", "Leaking", false}
}

function ENT:SetupDataTables()
	-- self.BaseClass would call itself forever from entities based on this one
	scripted_ents.GetStored("ix_power_base").t.SetupDataTables(self)

	self:NetworkVar("Entity", 0, "Reactor") -- not in the variables, entities can't be saved
end

function ENT:GetCapacity()
	return self.capacity
end

function ENT:GetGasAmount()
	return self:GetGas() / 100 * self:GetCapacity()
end

-- Only the ones that look like the item turn into it
function ENT:CanPickUp()
	return self:GetModel() == ix.item.list["gas_tank"].model
end

if (SERVER) then
	function ENT:OnInitialized()
		local physics = self:GetPhysicsObject()

		if (IsValid(physics) and self.bMovable) then
			physics:SetMass(self.mass)
			physics:EnableMotion(true)
			physics:Wake()
		end
	end

	-- Returns how much there was to take. Negative amounts fill it up.
	function ENT:TakeGas(amount)
		amount = math.min(amount, self:GetGasAmount())
		self:SetGas(math.Clamp(self:GetGas() - amount / self:GetCapacity() * 100, 0, 100))

		return amount
	end

	function ENT:OnTakeDamage(damageInfo)
		self:TakePhysicsDamage(damageInfo)
		ix.plugin.Get("electrical_department"):DamageTank(self, damageInfo)
	end
else
	local LEAK_SOUND = "eternalis/environment/ambience/loops/steam_pipes.wav"

	function ENT:GetStatus()
		if (self:GetLeaking()) then
			return L("powerGasLeaking")
		elseif (self:GetGas() <= 0) then
			return L("powerGasEmpty")
		end

		return L(self:GetConnected() and "powerGasConnected" or "powerGasFull", math.ceil(self:GetGas()))
	end

	function ENT:GetLampState()
		if (self:GetLeaking()) then
			return "fault"
		end

		return self:GetConnected() and "running" or nil
	end

	function ENT:Think()
		self:UpdateLoop(self:GetLeaking() and LEAK_SOUND or nil, 60, 0.5)

		if (self:GetLeaking()) then
			ix.plugin.Get("electrical_department"):EmitEffect(self, "gas")
		end
	end
end
