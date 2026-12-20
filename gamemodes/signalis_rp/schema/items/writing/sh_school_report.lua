
ITEM.name = "School Report"
ITEM.model = Model("models/eternalis/items/library/paper.mdl")
ITEM.description = "An old Zeugnis from a technical academy, kept flat and carefully. Someone held on to this."
ITEM.skin = 0

ITEM.weight = 0.05

ITEM.maxPages = 4
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/ROT_Zeugnis.png"

ITEM.pages = {
    {
        {"「School Report」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"- Zeugnis - Technical Academy - Final Year -", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[Mathematics .......................... Very good
Physics .................................... Very good
Engineering ............................. Good
Nation Studies ......................... Satisfactory
Physical Education ................. Good
Music ....................................... Very good]]
    },

    [[Remarks: A diligent and capable student with a particular talent for machines. Tends to daydream in lessons that do not interest them, and has been reminded more than once to take Nation Studies seriously.

Recommended for further training as a technician.]],

    [[On the back, in pencil, in a different hand:

"We're so proud of you. Don't forget to write."]]
}
