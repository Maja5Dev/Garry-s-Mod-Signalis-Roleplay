ITEM.name = "Type-75 'Protektor'"
ITEM.description = "A semi-automatic pistol. Fires 10mm ammunition from a 10-round magazine. Easy to use, high rate of fire."
ITEM.model = "models/weapons/signalis/w_signalis_cz75.mdl"
ITEM.class = "arc9_sig_protektor"
ITEM.weaponCategory = "sidearm"
ITEM.width = 2
ITEM.height = 1
ITEM.weight = 1.1
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("A common 10mm pistol. Ergonomic and extremely simple to handle.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
    pos = Vector(505.94, 417.79, 305.9),
    ang = Angle(25, 220, 0),
    fov = 3.35
}
