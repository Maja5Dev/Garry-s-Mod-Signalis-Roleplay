local PLUGIN = PLUGIN

PLUGIN.name = "Autocorrect"
PLUGIN.author = "Maya"
PLUGIN.description = "Fixes common typos in the chatbox while typing."
PLUGIN.license = [[meow]]

ix.lang.AddTable("english", {
	optAutocorrect = "Autocorrect",
	optdAutocorrect = "Fixes common typos while you type in the chat. Press backspace right after a word is fixed to get your own spelling back."
})

ix.config.Add("autocorrectEnabled", true, "Whether players can use autocorrect in the chat. Each player can still turn it off in their settings.", nil, {
	category = "chat"
})

ix.util.Include("cl_words.lua")
ix.util.Include("cl_plugin.lua")
