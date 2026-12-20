
ITEM.name = "REM-64 Radio Manual"
ITEM.model = Model("models/eternalis/items/library/magazine.mdl")
ITEM.description = "A worn red manual for the REM-64 field radio, with three yellow diamonds on the cover."
ITEM.skin = 2

ITEM.weight = 0.1

ITEM.maxPages = 6
ITEM.startFromPage0 = true
ITEM.backgroundPhoto = "eternalis/documents/TUT_Radio.png"

ITEM.pages = {
    {
        {"「REM-64 Field Radio - Operating Manual」", Color(255, 255, 255), TEXT_ALIGN_CENTER}
    },

    [[The REM-64 is a portable shortwave transceiver for communication between staff inside a facility and over short distances on the surface. It is issued to Security, technicians and anyone whose duties take them away from a fixed terminal.]],

    [[- Operation -
Turn the power dial until the indicator lights up. Set the frequency assigned to your unit with the tuning dial. Hold the transmit key while speaking and release it to listen. Speak slowly and clearly, the speaker is small and the line is noisy.]],

    [[- Radio Discipline -
Identify yourself at the start of every transmission. Keep messages short. Do not discuss classified matters over the radio, transmissions can be heard by anyone on the same frequency. End every transmission with "over" and every conversation with "out".]],

    [[- Interference -
Static, repeating tones and distorted voices are known to occur near the reactor and in deep shafts. Move to another location and try again.
If you hear a voice on an unassigned frequency, do not answer it. Note the frequency and the time and report it to your superior.]],

    [[- Care -
Keep the radio dry and away from extreme cold. Replace the battery when the indicator dims. A damaged radio is to be returned to Storage, not repaired by its user.]]
}
