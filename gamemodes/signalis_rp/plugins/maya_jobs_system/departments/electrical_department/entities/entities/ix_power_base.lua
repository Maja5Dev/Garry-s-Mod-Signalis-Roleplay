
-- Shared by everything the electrical department places. Entities based on this list what they network and save in
-- ENT.Variables as {type, name, default}.

ENT.Type = "anim"
ENT.PrintName = "Power Base"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.DisableDuplicator = true
ENT.RenderGroup = RENDERGROUP_BOTH -- the machine is opaque, its lamp isn't
ENT.bElectricalSaved = true
ENT.bNoPersist = true -- the electrical department plugin saves these itself

function ENT:SetupDataTables()
	local slots = {String = 1}
	self:NetworkVar("String", 0, "Label")

	for _, info in ipairs(self.Variables or {}) do
		local slot = slots[info[1]] or 0

		self:NetworkVar(info[1], slot, info[2])
		slots[info[1]] = slot + 1
	end
end

if (SERVER) then
	-- Sits flat against a wall, or stands on the floor facing whoever placed it.
	function ENT:SpawnFunction(client, trace, class)
		if (!trace.Hit) then return end

		local entity = ents.Create(class)
		local bFloor = math.abs(trace.HitNormal.z) > 0.7

		entity:SetAngles(bFloor and Angle(0, client:EyeAngles().y + 180, 0) or trace.HitNormal:Angle())
		entity:SetPos(trace.HitPos)
		entity:Spawn()

		local offset = -entity:OBBMins().x

		if (bFloor) then
			offset = trace.HitNormal.z > 0 and -entity:OBBMins().z or entity:OBBMaxs().z
		end

		entity:SetPos(trace.HitPos + trace.HitNormal * offset)
		entity:SetLabel(ix.plugin.Get("electrical_department"):GetNewName(entity))

		return entity
	end

	function ENT:Initialize()
		self:SetModel(self.savedModel or ix.config.Get(self.modelConfig))
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)

		for _, info in ipairs(self.Variables or {}) do
			self["Set" .. info[2]](self, info[3])
		end

		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:EnableMotion(false)
		end

		ix.plugin.Get("electrical_department"):AddNode(self)

		if (self.OnInitialized) then
			self:OnInitialized()
		end
	end

	function ENT:Use(activator)
		if (activator:IsPlayer() and activator:GetCharacter()) then
			ix.plugin.Get("electrical_department"):OpenPanel(activator, self)
		end
	end

	function ENT:GetSavedValues()
		local values = {Label = self:GetLabel()}

		for _, info in ipairs(self.Variables or {}) do
			values[info[2]] = self["Get" .. info[2]](self)
		end

		return values
	end

	function ENT:LoadSavedValues(values)
		self:SetLabel(values.Label or "")

		for _, info in ipairs(self.Variables or {}) do
			if (values[info[2]] != nil) then
				self["Set" .. info[2]](self, values[info[2]])
			end
		end
	end
else
	ENT.PopulateEntityInfo = true

	-- Call this from Think with the loop that should be heard now, or nothing for silence. Loops are played here and not
	-- on the server, because a sound that's stopped there while the entity gets deleted can keep playing for the players.
	function ENT:UpdateLoop(sound, level, volume)
		if (self.loopSoundPlaying == sound and self.loopVolume == volume) then return end

		self:StopLoop()

		if (sound) then
			self.loop = CreateSound(self, sound)
			self.loop:SetSoundLevel(level or 65)
			self.loop:PlayEx(volume or 1, 100)
		end

		self.loopSoundPlaying = sound
		self.loopVolume = volume
	end

	function ENT:StopLoop()
		if (self.loop) then
			self.loop:Stop()
			self.loop = nil
		end

		self.loopSoundPlaying = nil
		self.loopVolume = nil
	end

	function ENT:OnRemove()
		self:StopLoop()
	end

	-- A short line about how it's doing, shown when looking at it
	function ENT:GetStatus()
		return L(self:GetNetVar("powered", false) and "powerOn" or "powerOff")
	end

	-- What the lamp shows: "running", "warning" or "fault", or nothing while it's off
	function ENT:GetLampState()
		local plugin = ix.plugin.Get("electrical_department")

		return self:GetNetVar("powered", plugin:WorksUnwired(self)) and "running" or nil
	end

	-- All of the model at once, so see-through parts don't wait for DrawTranslucent
	function ENT:Draw()
		self:DrawModel()
	end

	-- The default one would draw the whole machine a second time
	function ENT:DrawTranslucent()
		ix.plugin.Get("electrical_department"):DrawLamp(self, self:GetLampState())
	end

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(self:GetLabel() != "" and self:GetLabel() or L(self.phrase))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L(self.phrase .. "Desc"))
		description:SizeToContents()

		local status = tooltip:AddRow("status")
		status:SetText(self:GetStatus())
		status:SizeToContents()
	end
end
