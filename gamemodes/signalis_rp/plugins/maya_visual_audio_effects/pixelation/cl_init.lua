
ix.option.Add("pixelationEffectEnable", ix.type.bool, true, {
	category = "Visual Effects"
})

ix.option.Add("pixelationEffectPixelSize", ix.type.number, 2, {
    category = "Visual Effects", min = 1, max = 16
})

local post_process = {
    Materials = {
        RT = nil,
        Mat = nil
    },
    Wait = 0
}

post_process.RebuildMaterials = function()
    if (post_process.Wait > SysTime()) then return end

    local w, h = ScrW(), ScrH()

    -- the size is in the names, or changing the resolution would keep using the old size
    local size = w .. "x" .. h

    post_process.Width, post_process.Height = w, h
    post_process.Materials.RT = GetRenderTarget("pixelation_rt_" .. size, w, h, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_SEPARATE, 1, 0, IMAGE_FORMAT_BGRA8888)
    post_process.Materials.Mat = CreateMaterial("pixelation_material_" .. size, "UnlitGeneric", {
        ["$basetexture"] = post_process.Materials.RT:GetName()
    })
    post_process.Materials.Mat:SetInt("$flags", bit.bor(post_process.Materials.Mat:GetInt("$flags"), 32768))
    post_process.Wait = SysTime() + 1
end

post_process.Draw = function()
    local mat, rt = post_process.Materials.Mat, post_process.Materials.RT

    if (not mat or not rt or post_process.Width != ScrW() or post_process.Height != ScrH()) then
        return post_process.RebuildMaterials()
    end

    -- Size 1 is a true 1:1 pass (softest allowed); 2+ downscales.
    local pixelLevel = math.max(1, math.floor(ix.option.Get("pixelationEffectPixelSize", 2) or 2))
    local w, h = ScrW(), ScrH()

    if (pixelLevel < 2) then return end

    render.CopyRenderTargetToTexture(render.GetScreenEffectTexture())

    local wDiv, hDiv = math.ceil(w / pixelLevel), math.ceil(h / pixelLevel)
    render.PushRenderTarget(post_process.Materials.RT, 0, 0, wDiv, hDiv)
        render.DrawTextureToScreenRect(render.GetScreenEffectTexture(), 0, 0, wDiv, hDiv)
    render.PopRenderTarget()

    surface.SetDrawColor(255, 255, 255)
    surface.SetMaterial(post_process.Materials.Mat)

    render.PushFilterMag(1)
        surface.DrawTexturedRect(0, 0, math.ceil(w * pixelLevel), math.ceil(h * pixelLevel))
    render.PopFilterMag()
end

--- Draw sharp world/HUD text after pixelation so it is not baked into the RT.
--- Always fires (even when the effect is off) so listeners only need one hook.
--- Runs in a 2D context ? wrap 3D2D in cam.Start3D() / cam.End3D().
--- Prefer PostDrawHUD for overhead text if other screenspace effects also run;
--- use this hook when you specifically need to paint immediately after the pixel pass.
function PLUGIN:RenderScreenspaceEffects()
    -- for effects that should be pixelated as well, also runs when the pixelation is off
    hook.Run("PrePixelationEffect")

    -- returning true means that something else has drawn its own pixelation, like the PSX rendering
    if (hook.Run("DrawPixelationEffect") != true and ix.config.Get("pixelationEffectEnable", true) == true and ix.option.Get("pixelationEffectEnable", true) == true) then
        post_process.Draw()
    end

    hook.Run("PostPixelationEffect")
end
