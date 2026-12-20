
ITEM.name = "Thermite Safety Notice"
ITEM.model = Model("models/eternalis/items/library/paper.mdl")
ITEM.description = "A folded safety notice that came packed with a pair of thermite flares."
ITEM.skin = 0

ITEM.weight = 0.05

ITEM.maxPages = 4
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/MED_Thermite.png"

ITEM.pages = {
    {
        {"「Thermite Flare - Safety Notice」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"- WARNING - Read before use -", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[Thermite flares are for cutting through welded doors, seized locks and frozen machinery. They are not light sources and not weapons.]]
    },

    [[1. Clear the area. Nobody stands closer than three meters.
2. Place the flare directly against the metal to be cut. Never hold it in your hand.
3. Strike the cap and step back at once. The flare burns at over 2000 degrees for about thirty seconds.
4. Do not look into the flame. Do not try to put it out with water.]],

    [[After use, leave the cut area to cool for at least five minutes before touching it. Molten metal stays hot long after it stops glowing.

Report every flare used to Storage. Thermite is a controlled material and its use is logged.]]
}
