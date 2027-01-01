ITEM.name = "Model 5k 'Oasis'"
ITEM.description = "A brand new sniper rifle made by the Eusan Nation. The Model 5k 'Oasis' is chambered in 7.62 ENPA - only issued to Special Operation Units."
ITEM.model = "models/weapons/arc9/w_uplp_orsis.mdl"
ITEM.class = "arc9_sig_orsis"
ITEM.weaponCategory = "primary"
ITEM.width = 7
ITEM.height = 2
ITEM.weight = 9
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("Chambered in 7.62×51mm, it delivers devastating stopping power and penetration. It can easily shred through the tankiest imperials.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(0, 200, 0),
	ang = Angle(0, 270, 0),
	fov = 12.05
}
