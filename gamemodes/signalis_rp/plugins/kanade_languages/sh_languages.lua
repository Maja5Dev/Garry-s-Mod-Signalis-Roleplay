local PLUGIN = PLUGIN

-- The order categories are listed in on the help tab, anything not in here is listed after them.
PLUGIN.categories = {
	"Common Languages",
	"Uncommon Languages",
	"Rare Languages",
	"Esoteric Languages",
	"Minor Languages"
}

-- name is the short name used in chat, formalName and description only show on the help tab.
-- unknown holds what listeners who don't know the language see, a list picks a random line each time.

-- Common
PLUGIN:RegisterLanguage("eusan", {
	name = "Eusan",
	formalName = "Eusan Standard",
	category = "Common Languages",
	description = "This is the everyday standard taught across Standard ships and stations. Even the Empire still teaches a version of it.",
	unknown = {
		ic = "%s speaks in clipped words you cannot place.",
		w = "%s whispers softly, but you catch nothing.",
		y = "%s yells in sharp sounds you don't understand.",
		scream = "%s screams in sounds you do not understand."
	}
})

PLUGIN:RegisterLanguage("signal_code", {
	name = "Signal Code",
	formalName = "Eusan Signal Code",
	category = "Common Languages",
	description = "Used by the military and civilians as an older and far more practical alternative to binary communication. Can communicate visually with things like lights or gestures, or with sounds via clicks or beeps. Offiziers are required to have basic fluency.",
	unknown = {
		ic = "%s taps in a pattern you cannot decode.",
		w = "%s clicks quietly in beats you do not follow.",
		y = "%s pounds out loud bursts you cannot fathom.",
		scream = "%s slams frantic signals you do not understand."
	}
})

PLUGIN:RegisterLanguage("esl", {
	name = "ESL",
	formalName = "Eusan Sign Language",
	category = "Common Languages",
	bSign = true,
	description = "It is the common sign language used across the Nation and Empire alike. It is especially useful on loud ships and work environments or communicating with those who are hearing impaired. It's relatively easy to learn and commonly taught, too.",
	unknown = {
		ic = "%s signs quickly, but you cannot follow.",
		w = "%s makes small signs you cannot read.",
		y = "%s throws wide signs you do not recognize.",
		scream = "%s signs frantically, but it means nothing to you."
	}
})

PLUGIN:RegisterLanguage("putonghua", {
	name = "Putonghua",
	formalName = "Eusan Technical Standard",
	category = "Common Languages",
	description = "Many locales keep it beside Standard for military orders, technical documents, and note-taking because the writing system is far more compact than the more analytical Eusan Standard. It is very difficult to learn, but basic fluency is a typical requirement of Offiziers. In many territories it even supercedes Standard, even if AEON isn't fond of it. Non-speakers often call it \"draft\" or \"Ara Ventspeak\".",
	unknown = {
		ic = "%s speaks in tones you do not recognize.",
		w = "%s whispers in soft tones you cannot follow.",
		y = "%s yells in sharp tones you cannot parse.",
		scream = "%s screams in rising tones you do not understand."
	}
})

-- Uncommon
PLUGIN:RegisterLanguage("kbsl", {
	name = "KBSL",
	formalName = "Kommando Battle-Sign",
	category = "Uncommon Languages",
	bSign = true,
	description = "A specialized military vernacular sign language designed to be more readable and robust than regular sign languages. It is more complex and time consuming to learn, so it is rarely taught to individuals who only stay their minimum conscription length or have no need for it. It is mandatory to achieve at least basic fluency for all NCOs and COs within the Nation.",
	unknown = {
		ic = "%s uses sharp hand signals you cannot read.",
		w = "%s gives low hand signs you do not follow.",
		y = "%s snaps harsh signals that mean nothing to you.",
		scream = "%s cuts the air with frantic signs you cannot decode."
	}
})

PLUGIN:RegisterLanguage("kityak", {
	name = "Kityak",
	formalName = "Kitezhyak",
	category = "Uncommon Languages",
	description = "Every town, camp, and settlement on Kitezh seems to pronounce words differently. It's a semi-homogenous local language, but you have to be careful who you learn it from. You'll be talking like you're from there in no time.",
	unknown = {
		ic = "%s speaks in clipped sounds you cannot place.",
		w = "%s whispers in fragments you cannot follow.",
		y = "%s yells in jagged phrases you do not understand.",
		scream = "%s screams in rough bursts you cannot parse."
	}
})

PLUGIN:RegisterLanguage("kaimal", {
	name = "Kaimal",
	formalName = "Vinetan",
	category = "Uncommon Languages",
	description = "Often spoken by the locals on Vineta as a common tongue, though other territories use it for this as well. Kaimal is said to mean \"sea-tongue\" in reference to Vineta.",
	unknown = {
		ic = "%s speaks quickly, but you cannot follow.",
		w = "%s whispers in clipped sounds you cannot parse.",
		y = "%s yells in forceful words you do not understand.",
		scream = "%s screams in rapid syllables you cannot decode."
	}
})

-- Rare
PLUGIN:RegisterLanguage("binary", {
	name = "Binary",
	category = "Rare Languages",
	description = "Machines and specialists mimic speech as digits, taps, or tones.",
	unknown = {
		ic = "%s recites numbers you cannot decode.",
		w = "%s whispers in short number bursts you cannot follow.",
		y = "%s yells in hard pulses you do not understand.",
		scream = "%s screams in harsh bursts that sound like code."
	}
})

PLUGIN:RegisterLanguage("urimal", {
	name = "Urimal",
	formalName = "High Vinetan",
	category = "Rare Languages",
	description = "A name that originally meant \"Our Language\" and originally acted as a language of status on Vineta. It is sometimes still used as a language of status, but it has been all but replaced by Eusan High Standard.",
	unknown = {
		ic = "%s speaks in smooth phrases you cannot follow.",
		w = "%s whispers in tight syllables you cannot parse.",
		y = "%s yells in sharp bursts you do not understand.",
		scream = "%s screams in rapid tones you cannot decode."
	}
})

PLUGIN:RegisterLanguage("jyutjyu", {
	name = "Jyutjyu",
	formalName = "Eusan High Standard",
	category = "Rare Languages",
	description = "Commonly spoken by AEON, the Kommissariat, and those of status. It is extremely difficult to learn, moreso than Eusan Technical Standard, and it is a requirement for senior Offiziers to learn at least basic fluency under normal circumstances. Sometimes called Buyani, but don't let a Kommissar hear you call it that.",
	unknown = {
		ic = "%s speaks in lively tones you cannot place.",
		w = "%s whispers quick fragments you do not follow.",
		y = "%s yells in bright bursts you cannot parse.",
		scream = "%s screams in harsh tones you do not understand."
	}
})

-- Esoteric
PLUGIN:RegisterLanguage("god_song", {
	name = "God-Song",
	formalName = "Song of the Gods",
	category = "Esoteric Languages",
	bHidden = true,
	-- The combining characters make the words look corrupted.
	description = "The language of the " .. utf8.char(0x63, 0x35e, 0x35f, 0x33f, 0x333, 0x6f, 0x35e, 0x35f, 0x33f, 0x333, 0x73,
		0x35e, 0x35f, 0x33f, 0x333, 0x6d, 0x35e, 0x35f, 0x33f, 0x333, 0x6f, 0x35e, 0x35f, 0x33f, 0x333, 0x73, 0x35e, 0x35f,
		0x33f, 0x333) .. ". The word of " .. utf8.char(0x332, 0x62, 0x332, 0x332, 0x65, 0x332, 0x332, 0x69, 0x332, 0x332,
		0x6e, 0x332, 0x332, 0x67, 0x332) .. ".",
	unknown = {
		ic = "%s speaks in distorted esoteric sounds that send shivers up your spine.",
		w = "%s whispers in arcane syllables you cannot fathom.",
		y = "%s yells warped words that break apart in your mind to mean nothing.",
		scream = "%s screams in an impossible way. You do not even understand this scream to contain words."
	}
})

-- Minor, old Earth languages. Hidden on the help tab until the character knows them.
local MINOR_LANGUAGES = {
	"Welsh", "Bulgarian", "Arabic", "Hindi", "Bengali", "Italian", "Portuguese", "Spanish", "Farsi", "Malay",
	"Swahili", "French", "Turkish", "Zulu", "Ukrainian", "Polish", "Serbian", "Scots Gaelic", "Irish", "Yiddish",
	"Czech", "Latin", "Latvian", "Dutch", "Estonian", "Lithuanian", "Norwegian", "Swedish", "Danish", "Icelandic",
	"Afrikaans", "Hokkien", "Wu", "Hakka", "Xiang", "Gan", "Indonesian", "Thai", "Vietnamese", "Tagalog",
	"Urdu", "Hebrew", "Greek", "Yoruba", "Amharic", "Pashto", "Punjabi", "Burmese", "Khmer", "Lao",
	"Tibetan", "Uyghur", "Mongolian", "Kazakh", "Romanian", "Finnish", "Hungarian", "Armenian", "Croatian", "Slovak",
	"Catalan", "Ainu", "Pawnee", "Sumerian", "Akkadian", "Sanskrit", "Avestan", "Gothic", "Hittite", "Faroese",
	"Navajo", "Breton", "Mazatec", "Choctaw", "Lakota", "Cree", "Igbo", "Shona", "Maori", "Olelo", "English",
	"Deutsch", "Nihongo", "Hanguko", "Euskara", "Suomi", "Magyar", "Polska", "Shqip", "Kartuli", "Azərbaycan",
	"Hayeren", "Oromoo", "Somali", "Hausa", "Amharinya", "Tigrinya", "Wolof", "Bamanankan", "Malagasy", "Luganda",
	"Kalaallisut", "Inuktitut", "Quechua", "Aymara", "Guarani", "Nahuatl", "Kiche", "Maya", "Tseltal", "Mixtec",
	"Cherokee", "Hopi", "Zuni", "Anishinaabemowin", "Innu", "Mi'kmaq", "Gwich'in", "Haida", "Tlingit", "Salish",
	"Bislama", "Tok Pisin", "Fijian", "Samoan", "Tongan", "Chamorro", "Marshallese", "Palauan", "Tahitian", "RapaNui",
	"Javanese", "Sundanese", "Madurese", "Balinese", "Minangkabau", "Buginese", "Makassarese", "Acehnese", "Tetum", "Iban",
	"Sinhala", "Tamil", "Telugu", "Kannada", "Malayalam", "Marathi", "Gujarati", "Oriya", "Assamese", "Maithili",
	"Santali", "Sindhi", "Nepali", "Dzongkha", "Bhojpuri", "Marwari", "Konkani", "Tulu", "Dogri", "Kashmiri",
	"Cebuano", "Ilocano", "Hiligaynon", "Waray", "Kapampangan", "Pangasinan", "Bikol", "Chavacano", "Maguindanao", "Tausug",
	"Belarusian", "Macedonian", "Bosnian", "Montenegrin", "Slovenian", "Luxembourgish", "Frisian", "Saterlandic", "Ladin", "Romansh",
	"Galician", "Asturian", "Aragonese", "Occitan", "Corsican", "Sardinian", "Sicilian", "Neapolitan", "Venetian", "Lombard",
	"Ancient Egyptian", "Coptic", "Phoenician", "Etruscan", "Elamite", "Lycian", "Lydian", "Pali", "Chamicuro", "Mapudungun", "Old Norse"
}

for _, name in ipairs(MINOR_LANGUAGES) do
	-- IDs only keep letters and underscores so they are easy to type, e.g. "Mi'kmaq" becomes "mikmaq".
	local uniqueID = name:lower():gsub("%s+", "_"):gsub("[^%w_]", "")

	PLUGIN:RegisterLanguage(uniqueID, {
		name = name,
		category = "Minor Languages",
		bHidden = true,
		description = "An old semi-forgotten language used by people of the past and potentially people today."
	})
end
