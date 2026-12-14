
if SERVER then
    for _, name in ipairs({"injury", "bleeding", "infected", "mood", "other"}) do
        resource.AddSingleFile("materials/kahs/" .. name .. ".png")
    end

    AddCSLuaFile("cl_health_view.lua")
    AddCSLuaFile("sh_config.lua")
    AddCSLuaFile("cl_plugin.lua")
    include("sh_config.lua")
    include("sv_plugin.lua")
else
    include("cl_plugin.lua")
end

PLUGIN.name = "Advanced healing system"
PLUGIN.author = "Maya (Kanade)"
PLUGIN.description = "Makes the healing system more advanced."
PLUGIN.license = [[meow]]

if SERVER then
    ix.config.Add("AdvancedHealingSystemEnabled", true, "Whether or to enable the advanced healing system.", nil, {
        category = "Advanced Healing System"
    })
    ix.config.Add("AdvancedHealingSystemLethal", false, "Whether health statuses are lethal", nil, {
        category = "Advanced Healing System"
    })
    ix.config.Add("AdvancedHealingSystemPlayersControl", false, "Whether players can change their own statuses", nil, {
        category = "Advanced Healing System"
    })
    ix.config.Add("AdvancedHealingSystemDamageSpeed", 1, "Speed of damage getting to the player from health statuses", nil, {
	    data = {min = 0.2, max = 3},
        category = "Advanced Healing System"
    })
end

ix.lang.AddTable("english", {
	cmdGiveHealthStatus = "Add a health status.",
	cmdHealthStatusError = "You do not have permission to change health statuses.",
	cmdRemoveHealthStatus = "Remove a health status.",
	cmdRemoveAllHealthStatuses = "Remove all health statuses.",
    cmdHealth = "Chceck your health",
})

ix.command.Add("GiveHealthStatus", {
    description = "@cmdGiveHealthStatus",
    superAdminOnly = false,
    arguments = {
        ix.type.string,
        ix.type.number,
        ix.type.bool,
        ix.type.bool
    },
    OnRun = function(self, client, status, time, bleeding, infected)
        if ix.config.Get("AdvancedHealingSystemEnabled", true) and (client:IsStaff() or ix.config.Get("AdvancedHealingSystemPlayersControl", false)) then
            client:GiveHealthStatus(status, time, bleeding or false, infected or false)
        else
            client:NotifyLocalized("cmdHealthStatusError")
        end
    end
})

ix.command.Add("RemoveHealthStatus", {
    description = "@cmdRemoveHealthStatus",
    superAdminOnly = false,
    arguments = {
        ix.type.string
    },
    OnRun = function(self, client, status)
        if ix.config.Get("AdvancedHealingSystemEnabled", true) and (client:IsStaff() or ix.config.Get("AdvancedHealingSystemPlayersControl", false)) then
            client:RemoveHealthStatus(status)
        else
            client:NotifyLocalized("cmdHealthStatusError")
        end
    end
})

ix.command.Add("RemoveAllHealthStatuses", {
    description = "@cmdRemoveAllHealthStatuses",
    superAdminOnly = false,
    OnRun = function(self, client)
        if ix.config.Get("AdvancedHealingSystemEnabled", true) and (client:IsStaff() or ix.config.Get("AdvancedHealingSystemPlayersControl", false)) then
            client:RemoveAllHealthStatuses()
        else
            client:NotifyLocalized("cmdHealthStatusError")
        end
    end
})

ix.command.Add("Health", {
    description = "@cmdHealth",
    superAdminOnly = false,
    OnRun = function(self, client)
        net.Start("kahs_viewHealthMenu")
            net.WriteTable(client:GetHealthStatus())
        net.Send(client)
    end
})
