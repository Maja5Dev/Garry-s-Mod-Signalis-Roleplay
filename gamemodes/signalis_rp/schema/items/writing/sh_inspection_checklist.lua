
ITEM.name = "Routine Inspection Checklist"
ITEM.model = Model("models/props_lab/clipboard.mdl")
ITEM.description = "A clipboard holding the standard checklist for facility rounds. Someone has already ticked the first box."
ITEM.skin = 0

ITEM.weight = 0.35

ITEM.maxPages = 5
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/Book_Clipboard.png"

ITEM.pages = {
    {
        {"「Routine Inspection Checklist」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    {
        {"- S-23 Sierpinski - Form V561 -", Color(253, 67, 2), TEXT_ALIGN_CENTER},
        [[To be carried out by the duty officer at the start of every shift. Tick each item once it has been checked in person. Do not tick items you have not seen with your own eyes. Report every deviation to the Administrator before the end of your shift.]]
    },

    [[[X] Pressure doors: all seals intact, all emergency releases closed and sealed.
[ ] Reactor ring: coolant pressure inside the green band, no alarms on the control panel.
[ ] Oxygen: reserve tanks above 60%, scrubbers running, no frost on the vents.
[ ] Power: fuse boxes closed, no missing or burnt fuses, no exposed cabling.]],

    [[[ ] Dormitories: headcount matches the roster. Note any unit that is missing or late.
[ ] Storage: seals on the ration and medical lockers unbroken. Count the autoinjectors.
[ ] Armory: all weapons present and signed out correctly. Count the ammunition.
[ ] Radio room: transmitter on the assigned frequency, logbook filled in.]],

    [[[ ] Observe each Replika you pass for signs of Persona degradation: repeated phrases, staring, refusal of orders, wandering into restricted areas.

Units showing these signs are to be reported, not confronted. Do not discuss your observations with other units.

Duty officer signature: ________________]]
}
