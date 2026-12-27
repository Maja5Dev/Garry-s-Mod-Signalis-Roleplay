
ENT.Type = "anim"
ENT.PrintName = "Fluorescence Examiner"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.bNoPersist = true -- The writing plugin saves examiners itself.

if (SERVER) then
	function ENT:SpawnFunction(client, trace)
		local entity = ents.Create("ix_writing_examiner")
		entity:SetPos(trace.HitPos + trace.HitNormal * 2)
		entity:SetAngles(Angle(0, client:EyeAngles().y - 180, 0))
		entity:Spawn()

		return entity
	end

	function ENT:Initialize()
		local model = ix.plugin.list["writing"].examinerModel

		-- In case the content with the examiner model isn't mounted.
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
			ix.plugin.list["writing"]:OpenExaminer(activator, self)
		end
	end
else
	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText("Fluorescence Examiner")
		name:SizeToContents()

		local description = tooltip:AddRowAfter("name", "description")
		description:SetText("A hooded desk lamp with a violet tube. Hold a document under it and some inks start to glow.")
		description:SizeToContents()
	end
end
