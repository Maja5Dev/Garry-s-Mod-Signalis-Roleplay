
ITEM.name = "Search Protocol"
ITEM.model = Model("models/eternalis/items/library/paper.mdl")
ITEM.description = "A typed Durchsuchungsprotokoll, the record of a dormitory search. Four ID photos are clipped to it."
ITEM.skin = 0

ITEM.weight = 0.05

ITEM.maxPages = 5
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/DET_Search.png"

ITEM.pages = {
    {
        {"「Search Protocol」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"- Durchsuchungsprotokoll - Dormitory B -", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[Search carried out on the orders of the Administrator following the reported theft of medical supplies from Storage. Four residents present. Search conducted by two Security units.]]
    },

    [[Bunk 1 - Nothing found.

Bunk 2 - One cassette, unlabeled. Contents: music, no lyrics. Returned to owner.

Bunk 3 - Three bottles of paracetamol, one roll of bandage, one autoinjector, wrapped in a shirt under the mattress. Confiscated. Resident claims they were planted.]],

    [[Bunk 4 - Handwritten letters, approx. twenty, addressed to a person on the surface. None were sent. Confiscated for review by the Administrator.

Shared locker - A drawing of a bird, pinned to the inside of the door. Left in place.]],

    [[Resident of Bunk 3 detained for questioning.

Recommendation: The resident of Bunk 4 should be observed. The letters suggest an attachment to life outside the facility that may affect performance.

Signed, Security]]
}
