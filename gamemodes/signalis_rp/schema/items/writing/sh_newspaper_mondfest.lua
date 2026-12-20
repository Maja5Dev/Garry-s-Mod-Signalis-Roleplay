
ITEM.name = "Der Beschützer: Mondfest"
ITEM.model = Model("models/eternalis/items/library/magazine.mdl")
ITEM.description = "An issue of Der Beschützer, the Nation's newspaper. Two articles share the front page."
ITEM.skin = 0

ITEM.weight = 0.1

ITEM.maxPages = 5
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/ROT_Mondfest.png"

ITEM.pages = {
    {
        {"「Der Beschützer」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"MOON FESTIVAL CELEBRATED ACROSS THE NATION", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[Despite the hardships of the war, citizens across the Nation came together this week to celebrate the Moon Festival. Lanterns were lit in every settlement, and extra rations of sweets were distributed to children and to the workers of the mining colonies.]]
    },

    [[In many facilities, Replika units joined in the celebrations for the first time. Administrators report that the festivities have had a noticeably positive effect on morale and productivity.]],

    {
        {"FIRE IN SETTLEMENT KILLS 27", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[A fire broke out in the workers' quarters of a settlement on the surface during the night of the festival. Twenty-seven residents were killed. The cause is believed to have been an unattended lantern.]]
    },

    [[Citizens are reminded never to leave open flames unattended and to keep corridors free of obstruction. Investigations into the fire are ongoing. Rumors that the fire was caused deliberately are false and should be reported.]]
}
