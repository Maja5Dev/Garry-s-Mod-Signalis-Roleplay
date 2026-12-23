
ENT.Type = "anim"
ENT.Base = "ix_maintenance_base"
ENT.PrintName = "Ventilation Unit"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.machineKind = "ventilation"
ENT.powerDemand = 15
ENT.phrase = "maintVentilation"
ENT.modelConfig = "maintenanceVentilationModel"
ENT.filterItem = "air_filter"
ENT.loopSound = "ambient/machines/city_ventpump_loop1.wav"

ENT.Variables = {
	{"Bool", "Enabled", true},
	{"Int", "Fault", 0},
	{"Float", "Condition", 100},
	{"Float", "Filter", 100}
}
