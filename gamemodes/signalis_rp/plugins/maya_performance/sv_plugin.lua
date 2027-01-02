-- The client can't tell if the server wants to hide something that it's already hiding by itself, and would show it
-- again. Props with a name can be turned on and off by the map, so they are left alone.
local CLASSES = {
	["prop_dynamic"] = true,
	["prop_dynamic_override"] = true,
	["env_sprite"] = true
}

function PLUGIN:OnEntityCreated(entity)
	timer.Simple(0, function()
		if (IsValid(entity) and CLASSES[entity:GetClass()] and entity:GetName() != "") then
			entity:SetNW2Bool("ixNoCulling", true)
		end
	end)
end
