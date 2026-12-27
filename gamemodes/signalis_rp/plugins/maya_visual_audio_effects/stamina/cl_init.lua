
local staminabluralpha = 0
local staminabluramount = 0
local staminablurmaxamount = 5

function PLUGIN:HUDPaint()
    local frametime = RealFrameTime()
    
    staminablurmaxamount = ix.option.Get("cheapBlur", false) and 10 or 5
    
    if (LocalPlayer().ixStaminaBreathe) then
        staminabluralpha = Lerp(frametime / 2, staminabluralpha, 255)
        staminabluramount = Lerp(frametime / 2, staminabluramount, staminablurmaxamount)
    else
        staminabluralpha = Lerp(frametime / 2, staminabluralpha, 0)
        staminabluramount = Lerp(frametime / 2, staminabluramount, 0)
    end
    
    -- blurring the whole screen is expensive, even when there's nothing to see
    if (staminabluralpha < 1) then return end

    ix.util.DrawBlurAt(0, 0, ScrW(), ScrH(), staminabluramount, 0.2, staminabluralpha)
end
