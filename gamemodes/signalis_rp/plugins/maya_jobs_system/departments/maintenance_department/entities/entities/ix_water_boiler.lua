
ENT.Type = "anim"
ENT.Base = "ix_maintenance_base"
ENT.PrintName = "Water Boiler"
ENT.Category = "Signalis Maintenance"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.machineKind = "boiler"
ENT.powerDemand = 25
ENT.phrase = "maintBoiler"
ENT.modelConfig = "maintenanceBoilerModel"
ENT.loopSound = "ambient/gas/steam_loop1.wav"

ENT.Variables = {
	{"Bool", "Enabled", true},
	{"Int", "Fault", 0},
	{"Float", "Condition", 100},
	{"Float", "Heat", 50},
	{"Float", "Temperature", 60}
}
