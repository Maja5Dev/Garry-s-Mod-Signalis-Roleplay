--[[
	ix.container.Register(model, {
		name = "Crate",
		description = "A simple wooden create.",
		width = 4,
		height = 4,
		locksound = "",
		opensound = ""
	})
]]--

ix.container.Register("models/props_junk/wood_crate001a.mdl", {
	name = "Crate",
	description = "A simple wooden crate.",
	width = 4,
	height = 4,
})

ix.container.Register("models/props_c17/lockers001a.mdl", {
	name = "Locker",
	description = "A white locker.",
	width = 4,
	height = 6,
})

ix.container.Register("models/props_wasteland/controlroom_storagecloset001a.mdl", {
	name = "Metal Cabinet",
	description = "A green metal cabinet.",
	width = 4,
	height = 5,
})

ix.container.Register("models/props_wasteland/controlroom_storagecloset001b.mdl", {
	name = "Metal Cabinet",
	description = "A green metal cabinet.",
	width = 4,
	height = 5,
})

ix.container.Register("models/props_wasteland/controlroom_filecabinet001a.mdl", {
	name = "File Cabinet",
	description = "A metal filing cabinet.",
	width = 5,
	height = 3
})

ix.container.Register("models/props_wasteland/controlroom_filecabinet002a.mdl", {
	name = "File Cabinet",
	description = "A metal filing cabinet.",
	width = 3,
	height = 6,
})

ix.container.Register("models/props_lab/filecabinet02.mdl", {
	name = "File Cabinet",
	description = "A metal filing cabinet.",
	width = 5,
	height = 3
})

ix.container.Register("models/props_c17/furniturefridge001a.mdl", {
	name = "Refrigerator",
	description = "A metal box for keeping food in.",
	width = 3,
	height = 5,
})

ix.container.Register("models/props_wasteland/kitchen_fridge001a.mdl", {
	name = "Large Refrigerator",
	description = "A large metal box for storing even more food in.",
	width = 5,
	height = 6,
})

ix.container.Register("models/props_junk/trashbin01a.mdl", {
	name = "Trash Bin",
	description = "What do you expect to find in here?",
	width = 2,
	height = 3,
})

ix.container.Register("models/props_trainstation/trashcan_indoor001a.mdl", {
	name = "Trash Bin",
	description = "What do you expect to find in here?",
	width = 2,
	height = 3,
})

ix.container.Register("models/props_junk/trashdumpster01a.mdl", {
	name = "Dumpster",
	description = "A dumpster meant to stow away trash. It emanates an unpleasant smell.",
	width = 6,
	height = 3
})

ix.container.Register("models/items/ammocrate_smg1.mdl", {
	name = "Ammo Crate",
	description = "A heavy crate that stores ammo.",
	width = 5,
	height = 3,
	OnOpen = function(entity, activator)
		local closeSeq = entity:LookupSequence("Close")
		entity:ResetSequence(closeSeq)

		timer.Simple(2, function()
			if (entity and IsValid(entity)) then
				local openSeq = entity:LookupSequence("Open")
				entity:ResetSequence(openSeq)
			end
		end)
	end
})

ix.container.Register("models/props_forest/footlocker01_closed.mdl", {
	name = "Footlocker",
	description = "A small chest to store belongings in.",
	width = 5,
	height = 3
})

ix.container.Register("models/Items/item_item_crate.mdl", {
	name = "Item Crate",
	description = "A crate to store some belongings in.",
	width = 5,
	height = 3
})

ix.container.Register("models/props_c17/cashregister01a.mdl", {
	name = "Cash Register",
	description = "A register with some buttons and a drawer.",
	width = 2,
	height = 1
})





-- New custom ones

ix.container.Register("models/tool cabinet a/tool cabinet a.mdl", {
	name = "Tool Cabinet",
	description = "A tool cabinet.",
	width = 4,
	height = 6,
})

ix.container.Register("models/tool cabinet ae/tool cabinet ae.mdl", {
	name = "Tool Cabinet",
	description = "A tool cabinet.",
	width = 4,
	height = 6,
})

ix.container.Register("models/tool cabinet b/tool cabinet b.mdl", {
	name = "Tool Cabinet",
	description = "A tool cabinet.",
	width = 4,
	height = 6,
})

ix.container.Register("models/tool cabinet be/tool cabinet be.mdl", {
	name = "Tool Cabinet",
	description = "A tool cabinet.",
	width = 4,
	height = 6,
})

ix.container.Register("models/gen spare parts/gen spare parts.mdl", {
	name = "Toolbox",
	description = "A long, rectangular toolbox.",
	width = 4,
	height = 2,
})

ix.container.Register("models/important_case/important_case.mdl", {
	name = "Valise",
	description = "A standard-issue suitcase for carrying luggage.",
	width = 5,
	height = 3,
})

ix.container.Register("models/signalis_rp/sig_filecab.mdl", {
	name = "Filing Cabinet",
	description = "A metal cabinet for files and documents.",
	width = 4,
	height = 6,
})

ix.container.Register("models/signalis_rp/sig_office_rack.mdl", {
	name = "Office Shelf",
	description = "A shelf for folders and office supplies.",
	width = 5,
	height = 5,
})

ix.container.Register("models/signalis_rp/sig_fridgerb.mdl", {
	name = "Refrigerator",
	description = "A tall refrigerator for storing food.",
	width = 5,
	height = 8,
})

ix.container.Register("models/signalis_rp/sig_fridgers.mdl", {
	name = "Small Refrigerator",
	description = "A small refrigerator for storing food.",
	width = 4,
	height = 4,
})

ix.container.Register("models/signalis_rp/sig_cabinet.mdl", {
	name = "Cabinet",
	description = "A low cabinet.",
	width = 6,
	height = 3,
})

ix.container.Register("models/signalis_rp/sig_medcabwall.mdl", {
	name = "Medicine Cabinet",
	description = "A wall cabinet for medical supplies.",
	width = 4,
	height = 4,
})

ix.container.Register("models/signalis_rp/sig_books_rack.mdl", {
	name = "Bookshelf",
	description = "A wide shelf full of books.",
	width = 7,
	height = 5,
})

ix.container.Register("models/signalis_rp/storagetrunk01a.mdl", {
	name = "Storage Trunk",
	description = "A big, sturdy trunk.",
	width = 6,
	height = 5,
})

ix.container.Register("models/signalis_rp/rhbzcrate.mdl", {
	name = "Red Case",
	description = "A red equipment case.",
	width = 5,
	height = 3,
})

ix.container.Register("models/signalis_rp/strncrate.mdl", {
	name = "Grey Case",
	description = "A grey equipment case.",
	width = 5,
	height = 3,
})

ix.container.Register("models/signalis_rp/equipment_crate.mdl", {
	name = "Equipment Crate",
	description = "A crate for heavy equipment.",
	width = 6,
	height = 4,
})

ix.container.Register("models/signalis_rp/trashcan.mdl", {
	name = "Trash Can",
	description = "A tall blue trash can.",
	width = 2,
	height = 4,
})

ix.container.Register("models/signalis_rp/pallet_crates_small.mdl", {
	name = "Pallet of Crates",
	description = "AEON crates strapped to a pallet.",
	width = 6,
	height = 6,
})

ix.container.Register("models/signalis_rp/pallet_crates_large.mdl", {
	name = "Large Pallet of Crates",
	description = "A wide stack of AEON crates strapped to a pallet.",
	width = 8,
	height = 6,
})
