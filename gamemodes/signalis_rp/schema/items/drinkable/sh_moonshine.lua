
ITEM.name = "Schwarzgebrannter"
ITEM.model = Model("models/the right mix/trm_vodka.mdl")
ITEM.description = "Home-distilled spirit without a label. Whoever made it hopefully knew what they were doing."

ITEM.width = 1
ITEM.height = 2
ITEM.addHunger = 0
ITEM.addThirst = 5
ITEM.addHealth = 0
ITEM.addStamina = 10
ITEM.eatSound = "npc/barnacle/barnacle_gulp2.wav"
ITEM.weight = 1
ITEM.alcoholic = true
ITEM.alcoholStrength = 45

-- a bad batch has methanol in it, only a reagent test kit can tell
-- see the "bad" data in the recipe and the provisions plugin
ITEM.testable = true
