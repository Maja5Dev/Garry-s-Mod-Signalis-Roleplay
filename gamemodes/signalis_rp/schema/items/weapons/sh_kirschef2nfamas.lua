ITEM.name = "Kirsche F2N"
ITEM.description = "A battle-tested weapon of Western Vinetan legacy, the F2N ‘Kirsche’ is chambered in 6.65x54mm and prized for its reliability and precision."
ITEM.model = "models/weapons/arc9/w_uplp_famas.mdl"
ITEM.class = "arc9_sig_famas"
ITEM.weaponCategory = "primary"
ITEM.width = 4
ITEM.height = 2
ITEM.weight = 5.1
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("A bullpup combat rifle with ambidextrous stock. Fires 6.65x54mm rounds in steel casing with burst module.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
    pos = Vector(505.94, 417.79, 305.9),
    ang = Angle(25, 220, 0),
    fov = 3.35
}
