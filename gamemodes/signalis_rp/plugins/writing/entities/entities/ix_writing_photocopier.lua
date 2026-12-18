
ENT.Type = "anim"
ENT.PrintName = "Photocopier"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.bNoPersist = true -- The writing plugin saves photocopiers itself.

if (SERVER) then
	function ENT:SpawnFunction(client, trace)
		local entity = ents.Create("ix_writing_photocopier")
		entity:SetPos(trace.HitPos + trace.HitNormal * 2)
		entity:SetAngles(Angle(0, client:EyeAngles().y - 180, 0))
		entity:Spawn()

		return entity
	end

	function ENT:Initialize()
		local model = ix.plugin.list["writing"].photocopierModel

		-- In case the content with the photocopier model isn't mounted.
		if (!util.IsValidModel(model)) then
			model = "models/props_c17/consolebox01a.mdl"
		end

		self:SetModel(model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)

		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:EnableMotion(false)
		end
	end

	function ENT:Use(activator)
		if (activator:IsPlayer()) then
			ix.plugin.list["writing"]:OpenPhotocopier(activator, self)
		end
	end
else
	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText("Photocopier")
		name:SizeToContents()

		local description = tooltip:AddRowAfter("name", "description")
		description:SetText("A bulky state-issue copying machine, humming and warm to the touch. Copies the writing of one document onto another.")
		description:SizeToContents()
	end
end
