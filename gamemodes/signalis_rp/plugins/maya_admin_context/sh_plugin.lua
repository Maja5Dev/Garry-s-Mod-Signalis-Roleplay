local PLUGIN = PLUGIN

PLUGIN.name = "Admin Context Menu"
PLUGIN.author = "Gary Tate, Maya"
PLUGIN.description = "Adds options for staff to the context menu of players, and an editor for their bodygroups."

ix.lang.AddTable("english", {
	adminContextInfo = "%s (%s) | Health: %d/%d | Armor: %d",
	adminContextDescription = "Edit Description",
	adminContextDescriptionHint = "The new description of this character.",
	adminContextDone = "You have changed the %s of %s."
})

if (SERVER) then
	ix.log.AddType("adminContext", function(client, target, what, value)
		return string.format("%s set the %s of %s to %s", client:Name(), what, target:Name(), value)
	end)
end

local function filter(self, entity, client)
	return IsValid(entity) and entity:IsPlayer() and entity:GetCharacter() != nil and client:IsStaff()
		and gamemode.Call("CanProperty", client, self.InternalName, entity) != false
end

local function finish(client, target, what, value)
	client:NotifyLocalized("adminContextDone", what, target:Name())
	ix.log.Add(client, "adminContext", target, what, value)
end

properties.Add("admin_player_info", {
	MenuLabel = "Player Info",
	Order = 420,
	MenuIcon = "icon16/user.png",
	Filter = filter,

	Action = function(self, entity)
		self:MsgStart()
			net.WriteEntity(entity)
		self:MsgEnd()
	end,

	Receive = function(self, length, client)
		local entity = net.ReadEntity()
		if (!self:Filter(entity, client)) then return end

		client:ChatNotifyLocalized("adminContextInfo", entity:Name(), entity:SteamName(), entity:Health(), entity:GetMaxHealth(), entity:Armor())
	end
})

-- a property with a submenu of percentages
local function addPercentProperty(uniqueID, label, icon, order, percents, onSet)
	properties.Add(uniqueID, {
		MenuLabel = label,
		Order = order,
		MenuIcon = icon,
		Filter = filter,
		Action = function() end,

		MenuOpen = function(self, option, entity)
			local menu = option:AddSubMenu()

			for _, percent in ipairs(percents) do
				menu:AddOption(percent .. "%", function()
					self:MsgStart()
						net.WriteEntity(entity)
						net.WriteUInt(percent, 7)
					self:MsgEnd()
				end)
			end
		end,

		Receive = function(self, length, client)
			local entity, percent = net.ReadEntity(), math.min(net.ReadUInt(7), 100)
			if (!self:Filter(entity, client) or !entity:Alive()) then return end

			onSet(entity, percent / 100)
			finish(client, entity, label:lower(), percent .. "%")
		end
	})
end

-- no 0%, killing someone shouldn't be a misclick away
addPercentProperty("admin_set_health", "Health", "icon16/heart.png", 421, {100, 75, 50, 25, 10}, function(target, fraction)
	target:SetHealth(math.max(math.Round(target:GetMaxHealth() * fraction), 1))
end)

addPercentProperty("admin_set_armor", "Armor", "icon16/shield.png", 422, {100, 75, 50, 25, 0}, function(target, fraction)
	target:SetArmor(math.Round(target:GetMaxArmor() * fraction))
end)

properties.Add("admin_set_description", {
	MenuLabel = "Edit Description",
	Order = 423,
	MenuIcon = "icon16/book_edit.png",
	Filter = filter,

	Action = function(self, entity)
		self:MsgStart()
			net.WriteEntity(entity)
		self:MsgEnd()
	end,

	Receive = function(self, length, client)
		local entity = net.ReadEntity()
		if (!self:Filter(entity, client)) then return end

		local character = entity:GetCharacter()

		client:RequestString("@adminContextDescription", "@adminContextDescriptionHint", function(text)
			text = string.Trim(text)

			-- they could have changed characters or left while it was being written
			if (text == "" or !IsValid(entity) or entity:GetCharacter() != character or !self:Filter(entity, client)) then return end

			character:SetDescription(text)
			finish(client, entity, "description", text)
		end, character:GetDescription())
	end
})

properties.Add("admin_bodygroups", {
	MenuLabel = "Edit Bodygroups",
	Order = 424,
	MenuIcon = "icon16/user_edit.png",

	Filter = function(self, entity, client)
		return filter(self, entity, client) and #entity:GetBodyGroups() > 1
	end,

	Action = function(self, entity)
		PLUGIN:OpenBodygroupEditor(entity, function(groups)
			self:MsgStart()
				net.WriteEntity(entity)
				net.WriteUInt(table.Count(groups), 8)

				for id, value in pairs(groups) do
					net.WriteUInt(id, 8)
					net.WriteUInt(value, 8)
				end
			self:MsgEnd()
		end)
	end,

	Receive = function(self, length, client)
		local entity = net.ReadEntity()
		if (!self:Filter(entity, client)) then return end

		local character = entity:GetCharacter()
		local groups = character:GetData("groups", {})

		for i = 1, net.ReadUInt(8) do
			local id, value = net.ReadUInt(8), net.ReadUInt(8)

			if (id < entity:GetNumBodyGroups() and value < entity:GetBodygroupCount(id)) then
				entity:SetBodygroup(id, value)
				groups[id] = value > 0 and value or nil
			end
		end

		character:SetData("groups", groups)
		finish(client, entity, "bodygroups", util.TableToJSON(groups))
	end
})

ix.util.Include("cl_bodygroups.lua")
