
ITEM.name = "Folded Note"
ITEM.model = Model("models/eternalis/items/library/paper.mdl")
ITEM.description = "A handwritten note with a small diagram: A, B, C, with an arrow looping back."
ITEM.skin = 0

ITEM.weight = 0.05

ITEM.maxPages = 3
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/MED_PumpHint.png"

ITEM.pages = {
    {
        {"「Folded Note」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    [[To whoever has the night shift in the pump room:

The coolant pumps have to be started in order. A first, then B, then C. If you start B before A is up to pressure, the line will knock and the whole ring shuts itself down, and then we're all sitting in the dark until the morning shift.]],

    [[Wait for the needle on A to stop shaking before you touch B. It takes longer than you think.
If it shuts down anyway, close all three valves and start over from A.

Don't call the technicians at night for this. You'll only get shouted at.
- K.]]
}
