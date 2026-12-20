
ITEM.name = "Autoinjector Leaflet"
ITEM.model = Model("models/eternalis/items/library/paper.mdl")
ITEM.description = "A folded instruction leaflet, the kind that comes packed in a box of autoinjectors."
ITEM.skin = 0

ITEM.weight = 0.05

ITEM.maxPages = 5
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/TUT_Injector.png"

ITEM.pages = {
    {
        {"「Autoinjector - Instructions for Use」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    [[The autoinjector delivers a single dose of emergency medication through clothing. It is meant to keep a wounded person alive until a medic arrives, not to replace treatment.]],

    [[1. Remove the safety cap.
2. Press the tip firmly against the outer thigh. Clothing does not need to be removed.
3. Hold for ten seconds until the injection is complete.
4. Massage the spot for a few seconds.]],

    [[Each injector can be used only once. Dispose of used injectors in the sharps container, never in general waste.
The effect lasts a short time. Get the wounded person to the infirmary as soon as possible.]],

    {
        {"- For Gestalts only -", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[Replikas do not respond to this medication. Use repair spray or repair patches for damaged Replikas, and report the damage to a technician.]]
    }
}
