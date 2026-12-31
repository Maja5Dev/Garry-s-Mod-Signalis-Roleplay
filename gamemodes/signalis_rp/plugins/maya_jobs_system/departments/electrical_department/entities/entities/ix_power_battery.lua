
ENT.Type = "anim"
ENT.Base = "ix_power_base"
ENT.PrintName = "Auxiliary Battery Array"
ENT.Category = "Signalis Electrical"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "battery"
ENT.phrase = "powerBattery"
ENT.modelConfig = "electricalBatteryModel"

ENT.Variables = {
	{"Bool", "Enabled", true},
	{"Float", "Charge", 0}, -- kilowatt hours
	{"Float", "Condition", 100},
	{"Float", "Flow", 0} -- kilowatts, negative while it supplies the grid
}

if (CLIENT) then
	function ENT:GetStatus()
		if (self:GetCondition() < ix.plugin.Get("electrical_department").batteryMinCondition) then
			return L("powerFailed")
		elseif (!self:GetEnabled()) then
			return L("powerSwitchedOff")
		elseif (self:GetFlow() < 0) then
			return L("powerDischarging")
		end

		return L(self:GetFlow() > 0 and "powerCharging" or "powerStandby")
	end

	function ENT:GetLampState()
		if (self:GetCondition() < ix.plugin.Get("electrical_department").batteryMinCondition) then
			return "fault"
		elseif (!self:GetEnabled()) then
			return
		end

		return self:GetFlow() < 0 and "warning" or "running"
	end

	function ENT:Think()
		if (self:GetLampState() == "fault") then
			ix.plugin.Get("electrical_department"):EmitEffect(self, "smoke")
		end
	end
end
