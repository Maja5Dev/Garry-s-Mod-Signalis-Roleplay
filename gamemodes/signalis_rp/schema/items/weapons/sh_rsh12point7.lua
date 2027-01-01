ITEM.name = "PW-12.7 'Dexteria'"
ITEM.description = "A large caliber combat revolver, PW-12.7 'Dexteria' is a Revolver for PSOU Officers and High AEON Officials."
ITEM.model = "models/weapons/arc9/w_uplp_rsh12.mdl"
ITEM.class = "arc9_sig_rsh12"
ITEM.weaponCategory = "secondary"
ITEM.width = 3
ITEM.height = 1
ITEM.weight = 4
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("Chambered in 12.7x55mm, the massive subsonic round delivers devastating stopping power, and can penetrate from level 5 to 6 armors.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(0, 200, 0),
	ang = Angle(0, 270, 0),
	fov = 12.05
}
