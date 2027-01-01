local PLUGIN = PLUGIN

-- The directions the signs of the doors are facing, the readers are on that side
local EAST, WEST, NORTH, SOUTH = Vector(1, 0, 0), Vector(-1, 0, 0), Vector(0, 1, 0), Vector(0, -1, 0)

local WORKSHOP = {"worker", "protektor"}
local STORAGE = {"worker", "medical", "protektor"}
local MEDICAL = {"medical"}
local PROTEKTOR = {"protektor"}
local COMMAND = {"command"}
local STAFF = {"staff"}

-- What needs a card on maps that start with the key, /DoorAccess can change all of it in game.
-- doors: the name of a door, or of one half of a double door, with its access and the side of the reader. Everyone can
--	leave from the other side.
-- elevators: the beginning of the names of the buttons, with the access for every floor. Only the buttons in the cabin
--	need a card, and one floor is free so that nobody is stuck on the others.
PLUGIN.maps = {
	rp_menger = {
		doors = {
			-- Command
			sig_doorright_17 = {COMMAND, NORTH}, -- Falke
			sig_doorright_18 = {COMMAND, SOUTH}, -- Kolibri Dorms
			sig_smalldoor_19 = {COMMAND, NORTH}, -- Adler
			sig_smalldoor_20 = {COMMAND, SOUTH}, -- Adler

			-- Protektor
			sig_doorright_5 = {WORKSHOP, NORTH}, -- Security, also the way to the workshop
			sig_smalldoor_5 = {PROTEKTOR, WEST}, -- Archive
			sig_smalldoor_66 = {{"worker"}, NORTH}, -- Workshop
			sig_smalldoor_67 = {{"worker"}, NORTH}, -- Storage of the workshop
			sig_smalldoor_14 = {STORAGE, WEST}, -- Storage
			sig_smalldoor_12 = {STORAGE, EAST}, -- Storage
			sig_doorright_14 = {PROTEKTOR, EAST}, -- Storch Dorms
			sig_doorright_15 = {PROTEKTOR, WEST}, -- Starling Dorms
			sig_doorright_16 = {PROTEKTOR, WEST}, -- Starling Dorms

			-- Staff
			sig_smalldoor_47 = {STORAGE, SOUTH}, -- Storage

			-- Medical
			sig_smalldoor_31 = {MEDICAL, NORTH}, -- ICU/HDU
			sig_smalldoor_32 = {MEDICAL, NORTH}, -- ICU/HDU
			sig_smalldoor_33 = {MEDICAL, NORTH}, -- ICU/HDU
			sig_doorright_32 = {MEDICAL, WEST}, -- Surgery
			sig_doorright_33 = {MEDICAL, EAST}, -- Morgue
			sig_smalldoor_38 = {MEDICAL, EAST}, -- Laboratory
			sig_smalldoor_40 = {MEDICAL, NORTH}, -- Laboratory
			sig_smalldoor_68 = {MEDICAL, NORTH}, -- Laboratory
			sig_smalldoor_25 = {STORAGE, WEST}, -- Storage
			sig_smalldoor_36 = {STORAGE, WEST}, -- Storage

			-- Factory
			sig_doorright_71 = {{"worker"}, NORTH}, -- Generators
			sig_doorright_75 = {{"worker"}, NORTH} -- Generators
		},

		elevators = {
			-- Protektor, Staff, Medical, Factory
			elevator_1_button_ = {WORKSHOP, nil, STAFF, STAFF},
			elevator_2_button_ = {WORKSHOP, nil, STAFF, STAFF},
			heavyele_button_ = {WORKSHOP, nil, STORAGE, WORKSHOP},

			-- Command, Protektor, Staff
			proele_button_ = {{"protektor", "command"}, PROTEKTOR, nil}
		}
	}
}
