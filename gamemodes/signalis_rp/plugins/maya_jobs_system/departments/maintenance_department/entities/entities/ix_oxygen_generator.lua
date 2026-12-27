
ENT.Type = "anim"
ENT.Base = "ix_maintenance_base"
ENT.PrintName = "Oxygen Generator"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.machineKind = "oxygen"
ENT.powerDemand = 20
ENT.phrase = "maintOxygen"
ENT.modelConfig = "maintenanceOxygenModel"
ENT.filterItem = "air_filter"
ENT.loopSound = "ambient/machines/transformer_loop.wav"

ENT.Variables = {
	{"Bool", "Enabled", true},
	{"Int", "Fault", 0},
	{"Float", "Condition", 100},
	{"Float", "Filter", 100}
}
