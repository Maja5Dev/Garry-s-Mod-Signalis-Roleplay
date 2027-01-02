local PLUGIN = PLUGIN

PLUGIN.name = "Terminals and cameras"
PLUGIN.author = "Maya"
PLUGIN.description = "Office terminals that run whatever program is on the diskette inside them, and the security cameras they can watch."

PLUGIN.useDistance = 128
PLUGIN.cameraRepairDistance = 200 -- cameras hang high up, so they can be repaired from further away
PLUGIN.maxLabelLength = 40

-- Where the picture of a camera is taken from, relative to its model, and how the model is turned to hang on a wall.
-- Models that aren't listed look straight ahead.
PLUGIN.cameraViews = {
	["models/signalis_rp/security_camera.mdl"] = {
		angles = Angle(18, -60, 0),
		offset = Vector(20, 9.3, 4.6),
		wallAngles = Angle(0, 0, 0)
	},
	["models/props/cs_assault/camera.mdl"] = {
		angles = Angle(18, 30, 0),
		offset = Vector(30, 20, 0), -- forward and left, seen along the angles above
		wallAngles = Angle(0, -90, 0)
	}
}

PLUGIN.defaultCameraView = {
	angles = Angle(0, 0, 0),
	offset = Vector(12, 0, 0),
	wallAngles = Angle(0, 0, 0)
}

-- Every program is a file in programs/ that calls this. A diskette runs a program by having its ID as ITEM.program.
--   name                                    phrase for the title of the program
--   icon                                    optional, its picture from cl_icons.lua
--   actions[name](terminal, client, a, b)   server, buttons of the program. a and b are always strings. Everyone at the
--                                           terminal gets the new state afterwards, unless it returns false
--   bNoDelay                                optional, don't limit how quickly the actions can be used
--   GetState(terminal, client)              server, table with everything the client needs to draw the program
--   OnEject(terminal)                       server, optional, the diskette is about to be taken out
--   Build(panel, state, window)             client, fills an empty panel
--   Update(panel, state, window)            client, the state changed while the program was open
PLUGIN.programs = {}

function PLUGIN:RegisterProgram(uniqueID, program)
	program.uniqueID = uniqueID
	program.actions = program.actions or {}
	self.programs[uniqueID] = program
end

-- The electrical department is optional. Without it, or without wires, everything always has power.
function PLUGIN:HasPower(entity)
	return entity:GetNetVar("powered", true)
end

function PLUGIN:GetCameraView(model)
	return self.cameraViews[model:lower()] or self.defaultCameraView
end

function PLUGIN:GetDepartmentOf(character)
	local jobs = ix.plugin.Get("maya_jobs_system")
	local job = jobs and jobs:GetJob(character)

	return job and job.department
end

-- Everything the music program can play, which is the songs of all the cassettes, by name.
function PLUGIN:GetTracks()
	local tracks = {}

	for uniqueID, item in pairs(ix.item.list) do
		if (item.base == "base_cassettes" and item.song) then
			tracks[#tracks + 1] = {id = uniqueID, song = item.song}
		end
	end

	table.sort(tracks, function(a, b)
		return a.song.name < b.song.name
	end)

	return tracks
end

ix.config.Add("terminalModel", "models/pult/sig_pult.mdl", "The model of newly spawned diskette terminals.", nil, {
	category = "Terminals and Cameras"
})

ix.config.Add("cameraModel", "models/signalis_rp/security_camera.mdl", "The model of newly spawned security cameras.", nil, {
	category = "Terminals and Cameras"
})

ix.config.Add("cameraHealth", 100, "How much damage a security camera takes before it stops working. 0 makes them unbreakable.", nil, {
	data = {min = 0, max = 1000},
	category = "Terminals and Cameras"
})

ix.config.Add("cameraRepairTime", 10, "How many seconds it takes to repair a security camera.", nil, {
	data = {min = 1, max = 120},
	category = "Terminals and Cameras"
})

ix.config.Add("cameraRepairRequireJob", true, "Whether only the electrical and maintenance departments (and staff) can repair security cameras.", nil, {
	category = "Terminals and Cameras"
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("sv_cameras.lua")
ix.util.Include("cl_icons.lua")
ix.util.Include("cl_plugin.lua")
ix.util.Include("programs/sh_communications.lua")
ix.util.Include("programs/sh_cameras.lua")
ix.util.Include("programs/sh_music.lua")
ix.util.Include("programs/sh_data.lua")

function PLUGIN:GetIconsForSpawnMenuItems(category)
	if (category == "Diskettes") then
		return "icon16/disk.png"
	end
end

-- Hooks into the electrical and supply departments if the server has them.
function PLUGIN:InitializedPlugins()
	local electrical = ix.plugin.Get("electrical_department")

	if (electrical and electrical.machines) then
		electrical.machines.ix_terminal = 5
		electrical.machines.ix_security_camera = 2
	end

	local supply = ix.plugin.Get("supply_department")

	if (!supply or !supply.categories or !supply.entries) then return end

	for _, category in ipairs(supply.categories) do
		if (category.id != "office") then continue end

		for _, entry in ipairs({
			{id = "terminal_programs", name = "Terminal Programs", cost = 60, items = {
				{"diskette_communications", 2}, {"diskette_music", 1}
			}},
			{id = "terminal_cameras", name = "Camera Program", cost = 120, bRestricted = true, items = {
				{"diskette_cameras", 1}
			}}
		}) do
			-- Lua refreshes run this again
			if (!supply.entries[entry.id]) then
				table.insert(category.entries, entry)
				supply.entries[entry.id] = entry
			end
		end
	end
end

local function AddTextProperty(uniqueID, info)
	properties.Add(uniqueID, {
		MenuLabel = info.label,
		Order = info.order,
		MenuIcon = info.icon,

		Filter = function(self, entity, client)
			return IsValid(entity) and info.classes[entity:GetClass()] and client:IsStaff()
				and gamemode.Call("CanProperty", client, uniqueID, entity) != false
		end,

		Action = function(self, entity)
			Derma_StringRequest(info.label, "", entity["Get" .. info.variable](entity), function(text)
				self:MsgStart()
					net.WriteEntity(entity)
					net.WriteString(text)
				self:MsgEnd()
			end)
		end,

		Receive = function(self, _, client)
			local entity = net.ReadEntity()
			local text = string.Trim(net.ReadString()):utf8sub(1, PLUGIN.maxLabelLength)

			if (text == "" or !self:Filter(entity, client)) then return end

			entity["Set" .. info.variable](entity, text)

			PLUGIN:RefreshAll()
			PLUGIN:SaveData()
		end
	})
end

AddTextProperty("terminal_label", {
	label = "Set Name",
	order = 400,
	icon = "icon16/tag_blue_edit.png",
	variable = "Label",
	classes = {ix_terminal = true, ix_security_camera = true}
})

AddTextProperty("camera_zone", {
	label = "Set Camera Zone",
	order = 401,
	icon = "icon16/map_edit.png",
	variable = "Zone",
	classes = {ix_security_camera = true}
})
