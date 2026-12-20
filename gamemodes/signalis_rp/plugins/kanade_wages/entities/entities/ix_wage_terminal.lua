
ENT.Type = "anim"
ENT.PrintName = "Payroll Terminal"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.bNoPersist = true -- the wages plugin saves its terminals itself

if (SERVER) then
	-- Faces away from whatever wall or floor it's placed on.
	function ENT:SpawnFunction(client, trace, class)
		local entity = ents.Create(class)
		entity:SetPos(trace.HitPos)
		entity:SetAngles(trace.HitNormal:Angle())
		entity:Spawn()

		return entity
	end

	function ENT:Initialize()
		self:SetModel(self.savedModel or ix.config.Get("wageTerminalModel"))
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)

		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:EnableMotion(false)
		end
	end

	function ENT:Use(activator)
		ix.plugin.Get("kanade_wages"):OpenCollectTerminal(activator, self)
	end
else
	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L("wageTerminal"))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L("wageTerminalDesc"))
		description:SizeToContents()
	end
end
