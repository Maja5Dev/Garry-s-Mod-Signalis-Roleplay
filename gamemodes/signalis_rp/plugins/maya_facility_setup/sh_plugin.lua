local PLUGIN = PLUGIN

PLUGIN.name = "Facility Setup"
PLUGIN.author = "Maya"
PLUGIN.description = "Clears the map and places every machine, wire, terminal and piece of furniture of the facility."
PLUGIN.license = [[meow]]

PLUGIN.map = "rp_menger_d_relit"

ix.util.Include("sv_layout.lua")
ix.util.Include("sv_plugin.lua")

ix.command.Add("FacilitySetup", {
	description = "@cmdFacilitySetup",
	superAdminOnly = true,
	OnRun = function(self, client)
		if (game.GetMap() != PLUGIN.map) then
			return "@facilityWrongMap", PLUGIN.map
		end

		return PLUGIN:Confirm(client, "setup", function()
			PLUGIN:SetupFacility(client)
		end)
	end
})

ix.command.Add("FacilitySetupUndo", {
	description = "@cmdFacilitySetupUndo",
	superAdminOnly = true,
	OnRun = function(self, client)
		if (!PLUGIN:GetBackup()) then
			return "@facilityNoBackup"
		end

		return PLUGIN:Confirm(client, "undo", function()
			PLUGIN:RestoreFacility(client)
		end)
	end
})
