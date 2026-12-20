
ITEM.name = "Labor Front Assignment"
ITEM.model = Model("models/eternalis/items/library/folder.mdl")
ITEM.description = "An Arbeiterfront assignment booklet from AEON, assigning a citizen to their place of work."
ITEM.skin = 1

ITEM.weight = 0.1

ITEM.maxPages = 5
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/ROT_Arbeiterfront.png"

ITEM.pages = {
    {
        {"「Labor Front Assignment」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"- Arbeiterfront-Zuweisung -", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[By decision of the Labor Front, the holder of this booklet is assigned to the facility named below. The assignment is effective on arrival and lasts until the holder is reassigned.]]
    },

    [[Facility: S-23 Sierpinski
Assignment: General duties
Housing: Facility dormitory
Rations: Standard

The holder will report to the Administrator on arrival and present this booklet.]],

    [[Every citizen serves the Nation where they are needed most. An assignment is not a punishment and not a reward. It is a duty.

Refusing an assignment, leaving an assigned facility without permission or exchanging assignments with another citizen are offences against the Labor Front.]],

    [[Keep this booklet on your person at all times. Loss of the booklet must be reported immediately.

Work is freedom. Rotfront!]]
}
