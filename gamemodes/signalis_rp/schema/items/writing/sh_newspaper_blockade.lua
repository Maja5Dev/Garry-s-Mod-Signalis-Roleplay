
ITEM.name = "Der Beschützer: Blockade"
ITEM.model = Model("models/eternalis/items/library/magazine.mdl")
ITEM.description = "An issue of Der Beschützer, the Nation's newspaper. The headline is about the Imperial blockade."
ITEM.skin = 0

ITEM.weight = 0.1

ITEM.maxPages = 5
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/ROT_Blockade.png"

ITEM.pages = {
    {
        {"「Der Beschützer」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"MILLIONS STARVE AS IMPERIAL BLOCKADE CONTINUES", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[The Empire has once again refused to lift its blockade of the outer colonies. Supply convoys carrying food and medicine have been turned back or fired upon, and the colonies are reporting severe shortages.]]
    },

    [[While the Empire's own people go without, its leaders continue to spend their resources on warships and on Replikas taken from the Nation. Refugees who escaped Imperial territory speak of empty markets and of families rationing a single meal across three days.]],

    [[The Nation's Navy continues to escort convoys through the blockade at great risk. Citizens are asked to support these efforts by observing rationing rules, reporting waste and volunteering for additional shifts.]],

    [[Every portion saved at home is a portion delivered to the front.
Every shift worked is a step closer to victory.

Stand with the Nation.]]
}
