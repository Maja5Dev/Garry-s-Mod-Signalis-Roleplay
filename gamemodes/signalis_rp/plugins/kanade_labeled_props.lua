local PLUGIN = PLUGIN

PLUGIN.name = "Labeled Props"
PLUGIN.author = "Maya (Kanade)"
PLUGIN.description = "Lets admins give props a custom name and description, shown when players look at them."

local MAX_NAME = 64
local MAX_DESCRIPTION = 1024

local ALLOWED_CLASSES = {
	["prop_physics"] = true,
	["prop_physics_multiplayer"] = true,
	["prop_dynamic"] = true
}

CAMI.RegisterPrivilege({
	Name = "Manage Text Props",
	MinAccess = "admin"
})

ix.lang.AddTable("english", {
	textPropUpdated = "You have updated this prop's text.",
	textPropCleared = "You have removed this prop's text.",
	textPropSpawned = "You have spawned a text prop.",
	textPropNoText = "You must provide a name or a description!",
	textPropBadModel = "'%s' cannot be spawned as a prop!"
})

ix.config.Add("textPropModel", "models/props_lab/binderblue.mdl", "The model /SpawnTextProp uses when no model is given.", nil, {
	category = "Text Props"
})

function PLUGIN:GetPropText(entity)
	return entity:GetNetVar("textPropName", ""), entity:GetNetVar("textPropDescription", "")
end

function PLUGIN:HasPropText(entity)
	local name, description = self:GetPropText(entity)

	return name != "" or description != ""
end

-- This plugin saves labelled props itself, so making one persistent as well would save it twice. Props that were already
-- persistent before being labelled are fine, see PostLoadData.
function PLUGIN:CanProperty(client, property, entity)
	if (property == "persist" and !entity:GetNetVar("Persistent", false) and self:HasPropText(entity)) then
		return false
	end
end

properties.Add("textprop_edit", {
	MenuLabel = "Edit Name & Description",
	Order = 410,
	MenuIcon = "icon16/comment_edit.png",

	Filter = function(self, entity, client)
		if (!IsValid(entity) or !ALLOWED_CLASSES[entity:GetClass()]) then return false end

		return client:IsStaff() and gamemode.Call("CanProperty", client, "textprop_edit", entity) != false
	end,

	Action = function(self, entity)
		PLUGIN:OpenEditor(entity, function(name, description)
			self:MsgStart()
				net.WriteEntity(entity)
				net.WriteString(name)
				net.WriteString(description)
			self:MsgEnd()
		end)
	end,

	Receive = function(self, length, client)
		local entity = net.ReadEntity()
		local name, description = net.ReadString(), net.ReadString()

		if (!self:Filter(entity, client)) then return end

		PLUGIN:SetPropText(entity, name, description)

		local bHasText = PLUGIN:HasPropText(entity)
		client:NotifyLocalized(bHasText and "textPropUpdated" or "textPropCleared")
		ix.log.Add(client, "textProp", entity:GetModel(), PLUGIN:GetPropText(entity))
	end
})

ix.command.Add("SpawnTextProp", {
	description = "Spawn a prop with a custom name and description where you are looking. Use quotes around each argument.",
	adminOnly = true,
    privilege = "Manage Text Props",
	arguments = {
		ix.type.string,
		bit.bor(ix.type.string, ix.type.optional),
		bit.bor(ix.type.string, ix.type.optional)
	},
	argumentNames = {"name", "description", "model"},
	OnRun = function(self, client, name, description, model)
		return PLUGIN:SpawnTextProp(client, name, description, model)
	end
})

if (CLIENT) then
	function PLUGIN:PopulateEntityInfo(entity, tooltip)
		if (!ALLOWED_CLASSES[entity:GetClass()]) then return end

		local name, description = self:GetPropText(entity)

		if (name != "") then
			local title = tooltip:AddRow("name")
			title:SetImportant()
			title:SetText(name)
			title:SizeToContents()
		end

		if (description != "") then
			local body = tooltip:AddRow("description")
			body:SetText(description)
			body:SizeToContents()
		end
	end

	function PLUGIN:OpenEditor(entity, onSave)
		if (IsValid(self.editor)) then
			self.editor:Remove()
		end

		local name, description = self:GetPropText(entity)

		local frame = vgui.Create("DFrame")
		frame:SetTitle("Edit Name & Description")
		frame:SetSize(420, 320)
		frame:Center()
		frame:MakePopup()
		self.editor = frame

		local nameLabel = frame:Add("DLabel")
		nameLabel:Dock(TOP)
		nameLabel:SetText("Custom name (leave blank for none)")

		local nameEntry = frame:Add("DTextEntry")
		nameEntry:Dock(TOP)
		nameEntry:SetMaximumCharCount(MAX_NAME)
		nameEntry:SetText(name)
		nameEntry:RequestFocus()

		local descriptionLabel = frame:Add("DLabel")
		descriptionLabel:Dock(TOP)
		descriptionLabel:DockMargin(0, 8, 0, 0)
		descriptionLabel:SetText("Custom description (leave blank for none)")

		local saveButton = frame:Add("DButton")
		saveButton:Dock(BOTTOM)
		saveButton:DockMargin(0, 8, 0, 0)
		saveButton:SetTall(28)
		saveButton:SetText("Save")

		local descriptionEntry = frame:Add("DTextEntry")
		descriptionEntry:Dock(FILL)
		descriptionEntry:SetMultiline(true)
		descriptionEntry:SetMaximumCharCount(MAX_DESCRIPTION)
		descriptionEntry:SetText(description)

		saveButton.DoClick = function()
			if (IsValid(entity)) then
				onSave(nameEntry:GetText(), descriptionEntry:GetText())
			end

			frame:Close()
		end
	end

	return
end

ix.log.AddType("textProp", function(client, model, name, description)
	return string.format("%s set the text of '%s' to '%s' / '%s'.", client:Name(), model, name, description)
end)

local function CleanText(text, maxLength)
	-- Helix's utf8 functions error on malformed text, so repair it first.
	text = utf8.force(tostring(text or "")):gsub("\r", "")

	return text:Trim():utf8sub(1, maxLength)
end

function PLUGIN:SetPropText(entity, name, description)
	name = CleanText(name, MAX_NAME):gsub("\n", " ")
	description = CleanText(description, MAX_DESCRIPTION)

	entity:SetNetVar("textPropName", name != "" and name or nil)
	entity:SetNetVar("textPropDescription", description != "" and description or nil)
end

function PLUGIN:SpawnTextProp(client, name, description, model)
	if (!IsValid(client)) then return end

	if (CleanText(name, MAX_NAME) == "" and CleanText(description, MAX_DESCRIPTION) == "") then
		return "@textPropNoText"
	end

	if (!model or model == "") then
		model = ix.config.Get("textPropModel")
	end

	if (!util.IsValidModel(model) or !util.IsValidProp(model)) then
		return "@textPropBadModel", model
	end

	-- Sandbox's own spawn function, places the prop flush against whatever the player is looking at.
	local entity = DoPlayerEntitySpawn(client, "prop_physics", model, 0)

	if (!IsValid(entity)) then return end

	local physics = entity:GetPhysicsObject()

	if (IsValid(physics)) then
		physics:EnableMotion(false)
	end

	-- PlayerSpawnedProp is deliberately not called, since the containers plugin would replace crates and lockers with
	-- real containers. The owner is what that hook would normally set.
	local character = client:GetCharacter()

	if (character) then
		entity:SetNetVar("owner", character:GetID())
	end

	self:SetPropText(entity, name, description)

	undo.Create("prop_physics")
		undo.SetPlayer(client)
		undo.AddEntity(entity)
	undo.Finish()
	client:AddCleanup("props", entity)

	ix.log.Add(client, "textProp", model, self:GetPropText(entity))

	return "@textPropSpawned"
end

local function FindLabelledProps()
	local result = {}

	for class in pairs(ALLOWED_CLASSES) do
		for _, entity in ipairs(ents.FindByClass(class)) do
			if (PLUGIN:HasPropText(entity)) then
				result[#result + 1] = entity
			end
		end
	end

	return result
end

function PLUGIN:SaveData()
	-- Never overwrite the saved props if they haven't been loaded successfully.
	if (!self.bLoaded) then return end

	local data = {}

	for _, entity in ipairs(FindLabelledProps()) do
		local name, description = self:GetPropText(entity)
		local physics = entity:GetPhysicsObject()
		local bodygroups, materials = {}, {}

		for _, group in ipairs(entity:GetBodyGroups() or {}) do
			local value = entity:GetBodygroup(group.id)

			if (value > 0) then
				bodygroups[#bodygroups + 1] = {group.id, value}
			end
		end

		for i = 0, 31 do
			local material = entity:GetSubMaterial(i)

			if (material and material != "") then
				materials[#materials + 1] = {i, material}
			end
		end

		data[#data + 1] = {
			name = name,
			description = description,
			class = entity:GetClass(),
			model = entity:GetModel(),
			pos = entity:GetPos(),
			angles = entity:GetAngles(),
			skin = entity:GetSkin(),
			scale = entity:GetModelScale(),
			color = entity:GetColor(),
			renderMode = entity:GetRenderMode(),
			material = entity:GetMaterial(),
			materials = materials,
			bodygroups = bodygroups,
			-- Helix changes the collision group while a prop is held with the physgun, and keeps the real one here.
			collision = entity.ixCollisionGroup or entity:GetCollisionGroup(),
			bFrozen = IsValid(physics) and !physics:IsMotionEnabled(),
			bPersistent = entity:GetNetVar("Persistent", false),
			mapID = entity:CreatedByMap() and entity:MapCreationID() or nil
		}
	end

	self:SetData(data)
end

local function CreateSavedProp(info)
	local entity = ents.Create(ALLOWED_CLASSES[info.class] and info.class or "prop_physics")

	if (!IsValid(entity)) then return end

	entity:SetModel(info.model)
	entity:SetPos(info.pos)
	entity:SetAngles(info.angles)

	if (info.class == "prop_dynamic") then
		entity:SetKeyValue("solid", "6") -- not solid by default, so it couldn't be looked at
	end

	entity:Spawn()
	entity:Activate()
	entity:SetSkin(info.skin or 0)
	entity:SetMaterial(info.material or "")
	entity:SetRenderMode(info.renderMode or RENDERMODE_NORMAL)
	entity:SetCollisionGroup(info.collision or COLLISION_GROUP_NONE)

	if (info.color) then
		entity:SetColor(Color(info.color.r, info.color.g, info.color.b, info.color.a))
	end

	if (info.scale and info.scale != 1) then
		entity:SetModelScale(info.scale, 0)
	end

	for _, v in ipairs(info.bodygroups or {}) do
		entity:SetBodygroup(v[1], v[2])
	end

	for _, v in ipairs(info.materials or {}) do
		entity:SetSubMaterial(v[1], v[2])
	end

	local physics = entity:GetPhysicsObject()

	if (IsValid(physics)) then
		physics:EnableMotion(!info.bFrozen)
	end

	return entity
end

-- Finds the prop that the persistence plugin has already restored for this entry.
local function FindPersistentProp(info)
	for _, entity in ipairs(ents.FindByClass(info.class)) do
		if (entity:GetNetVar("Persistent", false) and entity:GetModel() == info.model
		and entity:GetPos():DistToSqr(info.pos) < 1 and !PLUGIN:HasPropText(entity)) then
			return entity
		end
	end
end

-- Runs after every plugin's LoadData, so persistent props exist by now. Helix also calls this after a map cleanup.
function PLUGIN:PostLoadData()
	self.bLoaded = false

	for _, info in ipairs(self:GetData()) do
		if (!info.model or !isvector(info.pos) or !isangle(info.angles)) then continue end

		local entity

		if (info.mapID) then
			-- Props that belong to the map already exist, they only need their text back.
			entity = ents.GetMapCreatedEntity(info.mapID)

			if (!IsValid(entity) or entity:GetModel() != info.model) then continue end
		else
			entity = info.bPersistent and FindPersistentProp(info) or CreateSavedProp(info)
		end

		if (IsValid(entity)) then
			self:SetPropText(entity, info.name, info.description)
		end
	end

	self.bLoaded = true
end
