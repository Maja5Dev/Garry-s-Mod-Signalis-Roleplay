
ENT.Type = "anim"
ENT.PrintName = "Calibration Pod"
ENT.Category = "Signalis Medical"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.DisableDuplicator = true
ENT.bNoPersist = true -- the sanity plugin saves these itself

local function getPlugin()
	return ix.plugin.Get("maya_sanity")
end

-- the Replika lying in it, nil when it's empty
function ENT:GetPatient()
	local patient = self:GetNetVar("patient")

	return IsValid(patient) and patient or nil
end

-- only matters once the electrical department wired it up
function ENT:IsPowered()
	return self:GetNetVar("powered", true)
end

function ENT:IsCalibrating()
	return self:GetNetVar("calibratingUntil", 0) > CurTime()
end

if (SERVER) then
	local FALLBACK_MODEL = "models/props_lab/hev_case.mdl"
	local HUM = "ambient/machines/combine_shield_loop3.wav"
	local REACH = 200 -- how far the operator can walk away

	function ENT:SpawnFunction(client, trace)
		if (!trace.Hit) then return end

		local entity = ents.Create("ix_calibration_pod")
		entity:SetAngles(Angle(0, client:EyeAngles().y + 180, 0))
		entity:SetPos(trace.HitPos)
		entity:Spawn()
		entity:SetPos(trace.HitPos - Vector(0, 0, entity:OBBMins().z))

		return entity
	end

	function ENT:Initialize()
		local model = self.savedModel or ix.config.Get("calibrationPodModel")

		if (!util.IsValidModel(model)) then
			model = FALLBACK_MODEL
		end

		self:SetModel(model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)

		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:EnableMotion(false)
		end

		-- an invisible seat, so getting out, the camera and disconnecting inside are all handled by the game
		local seat = ents.Create("prop_vehicle_prisoner_pod")

		if (IsValid(seat)) then
			seat:SetModel("models/nova/airboat_seat.mdl")
			seat:SetKeyValue("vehiclescript", "scripts/vehicles/prisoner_pod.txt")
			seat:SetKeyValue("limitview", "1")
			seat:SetPos(self:LocalToWorld(Vector(0, 0, self:OBBMins().z + 12)))
			seat:SetAngles(self:LocalToWorldAngles(Angle(0, -90, 0)))
			seat:Spawn()
			seat:SetParent(self)
			seat:SetNoDraw(true)
			seat:SetNotSolid(true)
			seat.bNoPersist = true

			self:DeleteOnRemove(seat)
			self.seat = seat
		end
	end

	function ENT:OnSelectGetin(client)
		if (!client:Alive() or client:InVehicle() or self:GetPatient() or !IsValid(self.seat)) then return end

		client:EnterVehicle(self.seat)
	end

	function ENT:OnSelectStartcalibration(client)
		getPlugin():StartCalibration(self, client)
	end

	function ENT:OnSelectStopcalibration(client)
		if (self.run and client != self:GetPatient()) then
			self:StopRun("calibrationStopped")
		end
	end

	-- anything else the client sends
	function ENT:OnOptionSelected()
	end

	function ENT:StartRun(operator, patient)
		local time = ix.config.Get("calibrationTime", 60)

		self.run = {operator = operator, patient = patient, finish = CurTime() + time, memory = CurTime() + time / 2}
		self:SetNetVar("calibratingUntil", self.run.finish)

		self.hum = CreateSound(self, HUM)
		self.hum:PlayEx(0.6, 90)
		self:EmitSound("buttons/button9.wav", 65)
	end

	-- phrase is the reason it was cut short, nil when it finished
	function ENT:StopRun(phrase)
		local run = self.run
		if (!run) then return end

		self.run = nil
		self:SetNetVar("calibratingUntil", nil)
		self:EmitSound(phrase and "buttons/button10.wav" or "buttons/button3.wav", 65)

		if (self.hum) then
			self.hum:Stop()
			self.hum = nil
		end

		if (phrase) then
			for _, client in ipairs({run.operator, run.patient}) do
				if (IsValid(client)) then
					client:NotifyLocalized(phrase)
				end
			end
		else
			getPlugin():FinishCalibration(run.operator, run.patient)
		end
	end

	function ENT:Think()
		local patient = IsValid(self.seat) and self.seat:GetDriver()
		patient = IsValid(patient) and patient or nil

		if (self:GetPatient() != patient) then
			self:SetNetVar("patient", patient)
		end

		local run = self.run

		if (run) then
			if (patient != run.patient or !patient:Alive()) then
				self:StopRun("calibrationPatientLeft")
			elseif (!self:IsPowered()) then
				self:StopRun("calibrationNoPower")
			elseif (!IsValid(run.operator) or !run.operator:Alive()
			or run.operator:GetPos():DistToSqr(self:GetPos()) > REACH * REACH) then
				self:StopRun("calibrationOperatorLeft")
			elseif (run.finish <= CurTime()) then
				self:StopRun()
			elseif (run.memory and run.memory <= CurTime()) then
				run.memory = nil

				if (ix.config.Get("gestaltMemories", true)) then
					getPlugin():ShowMemory(patient)
				end
			end
		end

		self:NextThink(CurTime() + 0.25)

		return true
	end

	function ENT:OnRemove()
		if (self.hum) then
			self.hum:Stop()
		end
	end
else
	ENT.PopulateEntityInfo = true

	function ENT:GetEntityMenu(client)
		local options = {}
		local patient = self:GetPatient()

		if (!patient) then
			options["Get in"] = true
		elseif (patient != client) then
			options[self:IsCalibrating() and "Stop calibration" or "Start calibration"] = true
		end

		return options
	end

	-- the lights and the screen: ready, calibrating, no power
	function ENT:Draw()
		self:SetSkin(!self:IsPowered() and 2 or self:IsCalibrating() and 1 or 0)
		self:DrawModel()
	end

	function ENT:GetStatus()
		if (!self:IsPowered()) then
			return L("calibrationNoPower")
		elseif (self:IsCalibrating()) then
			return L("calibrationRunning", math.ceil(self:GetNetVar("calibratingUntil", 0) - CurTime()))
		end

		return L(self:GetPatient() and "calibrationReady" or "calibrationEmpty")
	end

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L("calibrationPod"))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L("calibrationPodDesc"))
		description:SizeToContents()

		local status = tooltip:AddRow("status")
		status:SetText(self:GetStatus())
		status:SizeToContents()
	end
end
