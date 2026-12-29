local PLUGIN = PLUGIN

PLUGIN.name = "Autocorrect"
PLUGIN.author = "Maya"
PLUGIN.description = "Suggests fixes for common typos in the chatbox, applied with tab."
PLUGIN.license = [[meow]]

ix.lang.AddTable("english", {
	optAutocorrect = "Autocorrect",
	optdAutocorrect = "Shows fixes for common typos above the text box while you type in the chat. Press tab to apply them.",
	autocorrectHint = "TAB to fix"
})

ix.config.Add("autocorrectEnabled", true, "Whether players can use autocorrect in the chat. Each player can still turn it off in their settings.", nil, {
	category = "chat"
})

ix.util.Include("cl_words.lua")
ix.util.Include("cl_data_common_1.lua")
ix.util.Include("cl_data_common_2.lua")
ix.util.Include("cl_data_common_3.lua")
ix.util.Include("cl_data_valid_1.lua")
ix.util.Include("cl_data_valid_2.lua")
ix.util.Include("cl_data_typos_1.lua")
ix.util.Include("cl_data_typos_2.lua")
ix.util.Include("cl_data_typos_3.lua")
ix.util.Include("cl_data_typos_4.lua")
ix.util.Include("cl_plugin.lua")
