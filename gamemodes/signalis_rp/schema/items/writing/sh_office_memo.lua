
ITEM.name = "Office Memo"
ITEM.model = Model("models/eternalis/items/library/paper.mdl")
ITEM.description = "A typed memo with the AEON triangles printed in the corner, circulated to all staff."
ITEM.skin = 0

ITEM.weight = 0.05

ITEM.maxPages = 4
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/DET_office_memo.png"

ITEM.pages = {
    {
        {"「Memorandum」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"- To all Staff of S-23 Sierpinski -", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[Effective immediately, the following changes to facility routine are in force until further notice.]]
    },

    [[1. Rations are reduced to two portions per day. The next supply transport has been delayed. Hoarding food in dormitories is forbidden and lockers will be checked.

2. Curfew begins at 22:00. Movement between sectors after curfew requires a signed pass from the Administrator.

3. The heating in the lower dormitories will be turned down to save power. Extra blankets can be collected from Storage.]],

    [[4. All radio traffic outside the assigned frequencies is to be reported. Listening to unknown broadcasts is a breach of protocol.

5. Staff are reminded that rumors about the supply situation damage morale. Questions are to be directed to your superior, not discussed among yourselves.

Glory to the Nation.
- Administration]]
}
