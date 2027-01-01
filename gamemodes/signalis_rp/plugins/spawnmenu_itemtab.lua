PLUGIN.name = "Spawn Menu: Items"; 
PLUGIN.author = "Rune Knight";
PLUGIN.description = "Adds a tab to the spawn menu which players can use to spawn items.";
PLUGIN.license = [[Copyright 2021 Rune Knight

This work is licensed under the Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International License. To view a copy of this license, visit http://creativecommons.org/licenses/by-nc-sa/4.0/ or send a letter to Creative Commons, PO Box 1866, Mountain View, CA 94042, USA.]];

--[[
	STEAM: https://steamcommunity.com/profiles/76561198028996329/
	DISCORD: Rune Knight#5972
]]

CAMI.RegisterPrivilege({
	Name = "Spawn Menu: Items - Spawning",
	MinAccess = "admin"
})

local iconTab = {
	[1] = {"Ammunition", "icon16/tab.png"}, -- :shrug:
	[2] = {"Weapons", "icon16/gun.png"},

	[10] = {"Clothing", "icon16/user_suit.png"},
	[11] = {"Consumables", "icon16/pill.png"},
	[12] = {"Medical", "icon16/heart.png"},

	[20] = {"Storage", "icon16/package.png"},

	[30] = {"Permits", "icon16/note.png"},
	[31] = {"Documents", "icon16/newspaper_delete.png"},
	[32] = {"Writing", "icon16/newspaper_add.png"},
	[33] = {"Photos", "icon16/photo.png"},
	[34] = {"Cards", "icon16/vcard.png"},

	[40] = {"Keys", "icon16/key.png"},
	[41] = {"Tools", "icon16/wrench.png"},
	[42] = {"Technical", "icon16/cog.png"},
	[43] = {"Cassettes", "icon16/music.png"},
	[44] = {"Diskettes", "icon16/disk.png"},

	[99] = {"Miscellaneous", "icon16/error.png"},
};

function PLUGIN:GetExpectedIcon(s)
	for k,v in pairs(iconTab) do
		if v[1] == s then
			return v[2];
		end
	end

	return hook.Run("GetIconsForSpawnMenuItems", s) or "icon16/folder.png";
end

if(SERVER) then
	util.AddNetworkString("spawnmenuspawnitem");

	ix.log.AddType("spawnmenuspawnitem", function(client, name)
		return string.format("%s has spawned \"%s\".", client:GetCharacter():GetName(), tostring(name))
	end);

	net.Receive("spawnmenuspawnitem", function(len, client)
		local u = net.ReadString();
		if(!CAMI.PlayerHasAccess(client, "Spawn Menu: Items - Spawning", nil)) then return end;
		local t = ix.item.list[u];
		if(t) then
			ix.item.Spawn(t.uniqueID, client:GetShootPos() + client:GetAimVector() * 84 + Vector(0, 0, 16));
			ix.log.Add(client, "spawnmenuspawnitem", t.name)
		end
	end);
else
	function PLUGIN:InitializedPlugins()
		if(SERVER) then return end;
		RunConsoleCommand("spawnmenu_reload"); -- If someone legit knows how to insert stuff into the spawn menu without breaking it or doing it before the spawn menu is created, please tell me. Otherwise, this is the best I got.
	end

	local PLUGIN = PLUGIN;

	-- Every result is a model icon, so short searches are capped to avoid a freeze
	local MAX_SEARCH_RESULTS = 150;

	local function GetItemName(item)
		return tostring((item.GetName and item:GetName()) or item.name or item.uniqueID);
	end

	-- Adds a search bar above the category tree, results replace the category's icons
	local function AddItemSearch(p)
		local resultPanel = vgui.Create("ContentContainer", p);
		resultPanel:SetVisible(false);
		resultPanel:SetTriggerSpawnlistChange(false);

		local previousPanel = nil;

		local entry = vgui.Create("DTextEntry", p.ContentNavBar);
		entry:Dock(TOP);
		entry:DockMargin(0, 0, 0, 3);
		entry:SetTall(20);
		entry:SetPlaceholderText("#spawnmenu.search");

		local function ShowResults()
			if(p.SelectedPanel != resultPanel) then
				previousPanel = p.SelectedPanel;
				p:SwitchPanel(resultPanel);
			end
		end

		local function Search()
			local query = string.Trim(entry:GetValue()):utf8lower();
			resultPanel:Clear();

			if(query == "") then
				if(p.SelectedPanel == resultPanel and IsValid(previousPanel)) then
					p:SwitchPanel(previousPanel);
				end
				return;
			end

			local results = {};
			for uid, item in pairs(ix.item.list) do
				local name = GetItemName(item);

				if(name:utf8lower():find(query, 1, true) or uid:lower():find(query, 1, true)) then
					results[#results + 1] = {name = name, uniqueID = uid};
				end
			end
			table.sort(results, function(a, b)
				if(a.name == b.name) then return a.uniqueID < b.uniqueID end;
				return a.name < b.name;
			end);

			local text = #results .. " results for \"" .. query .. "\"";
			if(#results > MAX_SEARCH_RESULTS) then
				text = text .. " (showing first " .. MAX_SEARCH_RESULTS .. ")";
			end

			local header = vgui.Create("ContentHeader", resultPanel);
			header:SetText(text);
			resultPanel:Add(header);

			for i = 1, math.min(#results, MAX_SEARCH_RESULTS) do
				spawnmenu.CreateContentIcon("item", resultPanel, {
					nicename = results[i].name,
					spawnname = results[i].uniqueID,
				});
			end

			ShowResults();
		end

		entry.OnChange = function()
			-- Wait for a pause in typing before rebuilding the icons
			timer.Create("ixSpawnMenuItemSearch", 0.2, 1, function()
				if(IsValid(p) and IsValid(entry)) then Search() end;
			end);
		end

		-- Return to the results when clicking the search bar after browsing a category
		entry.OnFocusChanged = function(_, gained)
			if(gained and string.Trim(entry:GetValue()) != "") then ShowResults() end;
		end

		entry.OnKeyCode = function(_, code)
			if(code == KEY_F1 or code == KEY_ESCAPE) then hook.Run("OnSpawnMenuClose") end;
		end
	end

	spawnmenu.AddCreationTab("Items", function()
		local p = vgui.Create("SpawnmenuContentPanel");
		local t, n = p.ContentNavBar.Tree, p.OldSpawnlists;

		AddItemSearch(p);
	
		local categoryList = {};

		local miscPriority = nil;
		for i, v in pairs(iconTab) do
			if v[1] == "Miscellaneous" then
				miscPriority = i;
			end
		end

		for uid, item in pairs(ix.item.list) do
			local found = false

			for i, v in pairs(iconTab) do
				if v[1] == item.category then
					categoryList[i] = categoryList[i] or {};
					table.ForceInsert(categoryList[i], item);
					found = true;
					break;
				end
			end

			if !found then
				categoryList[miscPriority] = categoryList[miscPriority] or {};
				table.ForceInsert(categoryList[miscPriority], item);
			end
		end

		for priority, itemList in SortedPairs(categoryList) do
			local categ = iconTab[priority][1];

			local icon16 = PLUGIN:GetExpectedIcon(categ);
			local node = t:AddNode(L(categ), icon16)
			node.DoClick = function(self)
				-- The items never change, so the icons only have to be made once
				if(IsValid(self.PropPanel)) then
					p:SwitchPanel(self.PropPanel);
					return;
				end;

				self.PropPanel = vgui.Create("ContentContainer", p);
				self.PropPanel:SetVisible(false);
				self.PropPanel:SetTriggerSpawnlistChange(false);
	
				for k, item in SortedPairsByMemberValue(itemList, "name") do
					spawnmenu.CreateContentIcon("item", self.PropPanel, {
						nicename = GetItemName(item),
						spawnname = item.uniqueID,
					})
				end
	
				p:SwitchPanel(self.PropPanel);
			end
		end
	
		local FirstNode = t:Root():GetChildNode(0);
		if (IsValid(FirstNode)) then
			FirstNode:InternalDoClick();
		end
	
		return p;
	
	end, "icon16/cog_add.png", 201);

	spawnmenu.AddContentType("item", function(p, data)
		local n = data.nicename;
		local u = data.spawnname;
		
		local icon = vgui.Create("SpawnIcon", p);
		icon:SetWide(128);
		icon:SetTall(128);
		icon:InvalidateLayout(true);

		local t = ix.item.list;
		local i = t[u];

		local mdl = (i.GetModel and i:GetModel()) or i.model;
		local skin = (i.GetSkin and i:GetSkin()) or i.skin or 0;
		local bdgroups = (i.GetBodyGroups and i:GetBodyGroups()) or i.bodyGroups;

		icon:SetModel(mdl, skin, bdgroups);
		icon:SetTooltip(n);

		icon.DoClick = function(s) 
			surface.PlaySound("ui/buttonclickrelease.wav");
			if(!CAMI.PlayerHasAccess(LocalPlayer(), "Spawn Menu: Items - Spawning", nil)) then 
				return;
			end

			net.Start("spawnmenuspawnitem");
				net.WriteString(u);
			net.SendToServer();
		end

		icon:InvalidateLayout(true);

		if (IsValid(p)) then
			p:Add(icon)
		end

		return icon;
	end);
end
