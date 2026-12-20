
ITEM.name = "Logistics Order"
ITEM.model = Model("models/eternalis/items/library/paper.mdl")
ITEM.description = "An S-23 Logistics order sheet from AEON, stamped in red and signed."
ITEM.skin = 0

ITEM.weight = 0.05

ITEM.maxPages = 4
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/RES_FuseOrder.png"

ITEM.pages = {
    {
        {"「S-23 Logistics Order」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"- AEON - S-23 Logistik -", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[Order confirmation for the next supply transport to S-23 Sierpinski. Items marked with * could not be supplied and are carried over to the next order.]]
    },

    [[Fuses, 40A ............................. 24 *
Valves, coolant line ............. 6
Cable reel ................................ 4
Oxygen tank ............................. 12
Repair spray ............................ 30
Thermite flare ......................... 10 *
Rations, standard ................... 400
Blood bag ................................. 8 *]],

    [[Note from Logistics: Fuses and thermite are being held back for the front. Until the next transport, the facility is to remove fuses from non-essential systems rather than request more. The Administrator decides which systems are non-essential.

Do not open crates before they have been counted by two members of staff.]]
}
