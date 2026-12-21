
ix.option.Add("sonicCracksEnabled", ix.type.bool, true, {
    category = "Sound Effects"
})

function soniccracks_cl(len, pl)
    if !(ix.option.Get("sonicCracksEnabled", true)) then return end

    local receivedString = net.ReadString()
    local receivedVect = net.ReadVector()

    if receivedVect then
        sound.Play(receivedString, receivedVect)
    else
        sound.Play(receivedString, LocalPlayer():GetPos())
    end
end
net.Receive("soniccracks", soniccracks_cl)

function soniccracks_dist_cl(len, pl)
    if !(ix.option.Get("sonicCracksEnabled", true)) then return end

    local receivedString = net.ReadString()
    local receivedVect = net.ReadVector()

    if receivedVect then
        sound.Play(receivedString, receivedVect)
    end
end
net.Receive("soniccracks_dist", soniccracks_dist_cl)
