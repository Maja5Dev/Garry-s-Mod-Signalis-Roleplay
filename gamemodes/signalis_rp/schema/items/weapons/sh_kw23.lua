ITEM.name = "KW-23 'Engage'"
ITEM.description = "A 4 Gauge heavy-duty shotgun. It obliterates anything in close range."
ITEM.model = "models/weapons/arc9/w_uplp_ks23.mdl"
ITEM.class = "arc9_sig_mammut"
ITEM.weaponCategory = "primary"
ITEM.width = 3
ITEM.height = 2
ITEM.weight = 5
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("Chambered in Barrikad-25 rounds, this shotgun rivals with the BW-5 in shoulder breaking competitions.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
    pos = Vector(505.94, 417.79, 305.9),
    ang = Angle(25, 220, 0),
    fov = 3.35
}
