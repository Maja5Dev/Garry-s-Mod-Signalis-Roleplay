
ENT.Type = "anim"
ENT.Base = "ix_maintenance_base"
ENT.PrintName = "Heater"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.machineKind = "heater"
ENT.powerDemand = 15
ENT.phrase = "maintHeater"
ENT.modelConfig = "maintenanceHeaterModel"

ENT.Variables = {
	{"Bool", "Enabled", true},
	{"Int", "Fault", 0},
	{"Float", "Condition", 100}
}
