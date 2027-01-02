local PLUGIN = PLUGIN

PLUGIN.name = "Item Inspection"
PLUGIN.author = "Maya"
PLUGIN.description = "Every item can be looked at from all sides, like in the game."

ix.lang.AddTable("english", {
	itemInspect = "Inspect",
	itemInspectControls = "Drag to turn, scroll to zoom, right click or %s to close"
})

-- OnCanRun is the only one that gets the entity of an item in the world, and its menu opens right after it
local function AddInspect(item)
	item.functions.Inspect = {
		name = "itemInspect",
		icon = "icon16/magnifier.png",
		OnClick = function(itemTable)
			PLUGIN:Inspect(itemTable, itemTable.inspectEntity)

			-- the server doesn't have to know
			return false
		end,
		OnRun = function()
			return false
		end,
		OnCanRun = function(itemTable)
			itemTable.inspectEntity = IsValid(itemTable.entity) and itemTable.entity or false
		end
	}
end

-- Items made in game, see the item forge plugin
function PLUGIN:ItemForged(item)
	AddInspect(item)
end

-- Other plugins add items too, they all exist one tick later
function PLUGIN:InitializedPlugins()
	timer.Simple(0, function()
		for _, item in pairs(ix.item.list) do
			if (!item.functions.Inspect) then
				AddInspect(item)
			end
		end
	end)
end

ix.util.Include("cl_plugin.lua")
