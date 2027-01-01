ITEM.name = "EIN-13"
ITEM.description = "Military version of the EIN-12. More robust, and has a semi-automatic mode."
ITEM.model = "models/weapons/arc9/w_uplp_spas.mdl"
ITEM.class = "arc9_sig_nashorn"
ITEM.weaponCategory = "primary"
ITEM.width = 4
ITEM.height = 2
ITEM.weight = 6
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("A pump-action combat shotgun with a collapsible stock. Fires 18.5mm buckshot rounds.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
    pos = Vector(505.94, 417.79, 305.9),
    ang = Angle(25, 220, 0),
    fov = 3.35
}
