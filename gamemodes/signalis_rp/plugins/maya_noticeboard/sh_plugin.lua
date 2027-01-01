local PLUGIN = PLUGIN

PLUGIN.name = "Noticeboard"
PLUGIN.author = "Maya"
PLUGIN.description = "Boards where players can pin documents from the writing plugin, for everyone to read."

PLUGIN.model = "models/signalis_rp/noticeboard.mdl"
PLUGIN.useDistance = 128

-- every document takes up one space
PLUGIN.columns = 8
PLUGIN.rows = 3

PLUGIN.ACTION_READ = 0
PLUGIN.ACTION_PIN = 1
PLUGIN.ACTION_TAKE = 2

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")

ix.inventory.Register("noticeboard", PLUGIN.columns, PLUGIN.rows)

ix.lang.AddTable("english", {
	noticeboard = "Noticeboard",
	noticeboardDesc = "A cork board for announcements, warnings and everything else people want to share.",
	noticeboardCount = "Notices: %d",
	noticeboardEmpty = "Nothing is pinned to the board.",
	noticeboardHint = "Click a notice to read it.",
	noticeboardChoose = "Choose a document",
	noticeboardNoDocuments = "You have no written documents",
	noticeboardPin = "Pin",
	noticeboardTake = "Take down",
	noticeboardTooFar = "You are too far from the noticeboard.",
	noticeboardBlank = "There is nothing written on that.",
	noticeboardFull = "There is no room left on the board.",
	noticeboardNotYours = "Only whoever pinned this notice can take it down."
})

ix.config.Add("noticeboardAnyoneTakes", false, "Whether everyone can take down notices, and not only staff and whoever pinned them.", nil, {
	category = "Noticeboard"
})
