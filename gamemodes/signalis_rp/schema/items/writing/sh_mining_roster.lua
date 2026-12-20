
ITEM.name = "Mining Team Roster"
ITEM.model = Model("models/eternalis/items/library/paper.mdl")
ITEM.description = "A torn page from a lined notebook, listing a mining shift. The header is stamped with an ADLR serial."
ITEM.skin = 3

ITEM.weight = 0.05

ITEM.maxPages = 3
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/Book_Clipboard_MineTeam.png"

ITEM.pages = {
    {
        {"「Mining Team Roster」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    [[Team assignment - Shaft 4

MNHR-55301  - laser, lead
MNHR-55302  - laser
LSTR-52217  - hauling
LSTR-52218  - hauling
ARAR-62118  - supports, tunnels]],

    [[Shift starts at 06:00. Check the oxygen tanks before you go down, not after.
Leave the lift unlocked for the hauling team.
If the shaft lights fail, stay where you are and wait for the Ara. She knows the way back.

- ADLR-88301, Supervisor]]
}
