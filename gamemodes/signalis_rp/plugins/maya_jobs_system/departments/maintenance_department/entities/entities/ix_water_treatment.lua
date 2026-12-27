
ENT.Type = "anim"
ENT.Base = "ix_maintenance_base"
ENT.PrintName = "Water Treatment Unit"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.machineKind = "treatment"
ENT.powerDemand = 15
ENT.phrase = "maintTreatment"
ENT.modelConfig = "maintenanceTreatmentModel"
ENT.filterItem = "water_filter"
ENT.loopSound = "ambient/machines/laundry_machine1_amb.wav"

ENT.Variables = {
	{"Bool", "Enabled", true},
	{"Int", "Fault", 0},
	{"Float", "Condition", 100},
	{"Float", "Filter", 100}
}
