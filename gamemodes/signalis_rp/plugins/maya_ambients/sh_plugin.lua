local PLUGIN = PLUGIN

PLUGIN.name = "Ambients"
PLUGIN.author = "Maya"
PLUGIN.description = "Little sounds that play around people from time to time, so the place feels alive."
PLUGIN.license = [[meow]]

local PATH = "eternalis/environment/ambience/oneshots/"

-- weight: how likely it is compared to the others
-- place: "far" is somewhere behind the walls, "near" is on a wall or ceiling of the room
-- where: "indoors" or "outdoors", both if there is none
PLUGIN.ambients = {
	-- the building itself
	structure = {weight = 5, place = "far", where = "indoors", level = 82, volume = {0.25, 0.45}, pitch = {80, 100}, sounds = {
		"metal_creak", "metal_long", "metal_texture", "metal_hinge", "metal_bang", "metal_chain", "deep_thud"
	}},
	-- someone uses a door or an elevator, far away
	doors = {weight = 5, place = "far", where = "indoors", level = 82, volume = {0.25, 0.4}, pitch = {90, 102}, sounds = {
		"door_slam_01", "door_slam_02", "door_slam_03", "door_slam_04", "door_reverb", "gate_close_01", "gate_close_02",
		"gate_open_01", "bunker_door", "elevator_run", "elevator_door_open", "elevator_door_close"
	}},
	-- water and steam in the walls
	pipes = {weight = 4, place = "near", where = "indoors", level = 70, volume = {0.3, 0.5}, pitch = {90, 105}, sounds = {
		"water_a_01", "water_a_02", "water_a_03", "water_b_01", "water_b_02", "water_b_03", "water_runoff", "water_pump",
		"steam_burst", "cooling_a", "cooling_b", "handwheel"
	}},
	-- lamps and machines in the room
	machines = {weight = 3, place = "near", where = "indoors", level = 65, volume = {0.2, 0.35}, pitch = {95, 105}, sounds = {
		"light_01", "light_02", "degauss", "mechanism", "printer", "compressor_stop", "postbox"
	}},
	-- a train goes past
	trains = {weight = 2, place = "far", level = 85, volume = {0.25, 0.45}, pitch = {85, 100}, sounds = {
		"train_a_01", "train_a_02", "train_a_03", "train_b_01", "train_b_02", "train_b_03", "train_c_01", "train_c_02", "train_c_03"
	}},
	wind = {weight = 6, place = "far", where = "outdoors", level = 85, volume = {0.4, 0.7}, pitch = {85, 105}, sounds = {
		"gust_01", "gust_02", "gust_03"
	}},
	-- metal in the wind
	yard = {weight = 3, place = "far", where = "outdoors", level = 82, volume = {0.2, 0.4}, pitch = {75, 95}, sounds = {
		"metal_creak", "metal_hinge", "metal_chain", "gate_close_01", "gate_open_01", "bunker_door"
	}},
	-- rare, nobody knows what these are
	unknown = {weight = 0.5, place = "far", level = 85, volume = {0.15, 0.3}, pitch = {70, 90}, sounds = {
		"call_far", "boom_dark"
	}}
}

function PLUGIN:GetAmbientSound(name, index)
	local ambient = self.ambients[name]

	if ambient and ambient.sounds[index] then
		return PATH .. ambient.sounds[index] .. ".wav"
	end
end

ix.config.Add("ambientsEnabled", true, "Whether little ambient sounds play around people", nil, {
	category = "Ambients"
})
ix.config.Add("ambientsMaps", "rp_menger_*", "The maps the ambient sounds play on, with commas between them. * stands for anything: rp_menger_* is every map that starts with rp_menger_, and * alone is every map.", nil, {
	category = "Ambients"
})
ix.config.Add("ambientsMinDelay", 35, "Fewest seconds between two ambient sounds for someone", nil, {
	data = {min = 5, max = 900},
	category = "Ambients"
})
ix.config.Add("ambientsMaxDelay", 110, "Most seconds between two ambient sounds for someone", nil, {
	data = {min = 5, max = 900},
	category = "Ambients"
})

ix.option.Add("ambientsEnabled", ix.type.bool, true, {
	category = "Ambients"
})
ix.option.Add("ambientsVolume", ix.type.number, 1, {
	category = "Ambients", min = 0.1, max = 2, decimals = 1
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
