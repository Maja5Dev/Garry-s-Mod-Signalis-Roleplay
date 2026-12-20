
ITEM.name = "Red Leaflet"
ITEM.model = Model("models/eternalis/items/library/paper.mdl")
ITEM.description = "A creased leaflet printed on cheap red paper. Possession of Imperial propaganda is a punishable offence."
ITEM.skin = 0

ITEM.weight = 0.05

ITEM.maxPages = 4
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/DET_RedNote.png"

ITEM.pages = {
    {
        {"「Red Leaflet」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"- TO THE WORKERS OF THE NATION -", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[Your leaders tell you that the Empire starves its people. Ask yourself why your own rations grow smaller every month. Ask yourself where the food goes.]]
    },

    [[The Nation calls you free, yet it decides where you work, where you sleep and what you may listen to. It makes copies of people and calls them citizens. It sends them into the mines and the war, and when they break, it makes more.]],

    [[The Empire offers safe passage, food and honest work to any who cross over.
You do not have to die for them.

Burn this leaflet after reading.]]
}
