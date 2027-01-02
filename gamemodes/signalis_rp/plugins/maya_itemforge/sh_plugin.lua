local PLUGIN = PLUGIN

PLUGIN.name = "Item Forge"
PLUGIN.author = "Maya"
PLUGIN.description = "Lets staff make new item types in game. They have their own uniqueID, so they work like items made in files."

-- uniqueID = definition, only has what was set in the editor
PLUGIN.items = PLUGIN.items or {}

-- in front of every uniqueID, so they can never replace an item made in a file
PLUGIN.prefix = "forge_"

PLUGIN.ACTION_GIVE = 0
PLUGIN.ACTION_ARCHIVE = 1
PLUGIN.ACTION_RESTORE = 2
PLUGIN.ACTION_DELETE = 3

-- net messages can't be bigger than 64 KB
PLUGIN.maxNetSize = 60000
PLUGIN.maxGive = 20

ix.command.Add("ItemForge", {
	description = "@cmdItemForge",
	adminOnly = true,
	OnRun = function(self, client)
		net.Start("ixItemForgeOpen")
		net.Send(client)
	end
})

-- the command registers the privilege
function PLUGIN:HasAccess(client)
	return CAMI.PlayerHasAccess(client, "Helix - ItemForge", nil) == true
end

ix.util.Include("sh_fields.lua")
ix.util.Include("sh_items.lua")
ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
