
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
ENT.loopSound = "eternalis/environment/ambience/loops/steam_pipes.wav"
ENT.loopSoundVolume = 0.35

ENT.Variables = {
	{"Bool", "Enabled", true},
	{"Int", "Fault", 0},
	{"Float", "Condition", 100},
	{"Float", "Heat", 50},
	{"Float", "Temperature", 60}
}
