local PLUGIN = PLUGIN

local OLD_MODEL = "models/vehicles/prisoner_pod_inner.mdl" -- what pods used before they had their own model

-- the electrical department powers machines on this list once they're wired to a junction box
function PLUGIN:InitializedPlugins()
	local electrical = ix.plugin.Get("electrical_department")

	if electrical and electrical.machines then
		electrical.machines.ix_calibration_pod = 25
	end
end

function PLUGIN:CanOperatePod(client)
	if client:IsStaff() or !KAHS_GetMedicalKnowledge then return true end

	return KAHS_GetMedicalKnowledge(client) >= ix.config.Get("calibrationKnowledge", 1)
end

function PLUGIN:StartCalibration(pod, operator)
	local patient = pod:GetPatient()
	if !patient or patient == operator or pod.run or !operator:Alive() then return end

	if !self:CanOperatePod(operator) then
		operator:NotifyLocalized("calibrationNoKnowledge")
	elseif !pod:IsPowered() then
		operator:NotifyLocalized("calibrationNoPower")
	elseif !self:CanDegrade(patient) then
		operator:NotifyLocalized("calibrationOnlyReplikas")
	elseif (patient.ixNextCalibration or 0) > CurTime() then
		operator:NotifyLocalized("calibrationCooldown", math.ceil((patient.ixNextCalibration - CurTime()) / 60))
	else
		pod:StartRun(operator, patient)
	end
end

function PLUGIN:FinishCalibration(operator, patient)
	patient.ixNextCalibration = CurTime() + ix.config.Get("calibrationCooldown", 10) * 60

	self:AddPersonaDegradation(patient, -ix.config.Get("calibrationAmount", 30), true)
	patient:AddSanity(20)
	hook.Run("ReplikaCalibrated", operator, patient)

	patient:NotifyLocalized("calibrationDonePatient")
	operator:NotifyLocalized("calibrationDone")
	ix.log.Add(operator, "calibration", patient:Name())
end

ix.log.AddType("calibration", function(client, name)
	return string.format("%s calibrated %s.", client:Name(), name)
end, FLAG_NORMAL)

-- The game doesn't know about the walls of the pod, so whoever gets out is put in front of it
function PLUGIN:PlayerLeaveVehicle(client, vehicle)
	local pod = vehicle:GetParent()
	if !IsValid(pod) or pod:GetClass() != "ix_calibration_pod" then return end

	timer.Simple(0, function()
		if !IsValid(client) or !IsValid(pod) or !client:Alive() or client:InVehicle() then return end

		local position = pod:LocalToWorld(Vector(58, 0, pod:OBBMins().z + 4))
		local mins, maxs = client:GetHull()

		local trace = util.TraceHull({
			start = position,
			endpos = position,
			mins = mins,
			maxs = maxs,
			filter = client,
			mask = MASK_PLAYERSOLID
		})

		if !trace.Hit then
			client:SetPos(position)
		end
	end)
end

function PLUGIN:SaveData()
	local pods = {}

	for _, entity in ipairs(ents.FindByClass("ix_calibration_pod")) do
		pods[#pods + 1] = {pos = entity:GetPos(), angles = entity:GetAngles(), model = entity:GetModel()}
	end

	self:SetData({pods = pods})
end

function PLUGIN:LoadData()
	for _, info in ipairs((self:GetData() or {}).pods or {}) do
		local entity = ents.Create("ix_calibration_pod")
		entity.savedModel = info.model != OLD_MODEL and info.model or nil
		entity:SetPos(info.pos)
		entity:SetAngles(info.angles)
		entity:Spawn()
	end
end
