ITEM.name = "Type-84 'Drache'"
ITEM.description = "A sleek and efficient submachine gun designed for rapid deployment, featuring a collapsible stock for easy storage and maneuverability."
ITEM.model = "models/weapons/signalis/w_signalis_mp5.mdl"
ITEM.class = "arc9_sig_drache"
ITEM.weaponCategory = "primary"
ITEM.width = 3
ITEM.height = 2
ITEM.weight = 2.5

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("Fires 8mm compact ammunition in either semi-automatic or 3-round bursts, offering a balanced mix of precision and firepower. With a 30-round magazine, it's perfect for close-quarters combat, delivering consistent, controlled bursts in any environment.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(-200, 0, 0),
	ang = Angle(0, 0, 0),
	fov = 9.53
}
