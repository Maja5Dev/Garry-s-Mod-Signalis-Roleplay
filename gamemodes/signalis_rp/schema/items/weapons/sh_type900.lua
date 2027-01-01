ITEM.name = "Type-900 '標準'"
ITEM.description = "A standard 10mm pistol, the Type-900 is the standard issued pistol used by the Imperial military, and Navy."
ITEM.model = "models/weapons/arc9/w_uplp_beretta.mdl"
ITEM.class = "arc9_sig_m9"
ITEM.weaponCategory = "secondary"
ITEM.width = 2
ITEM.height = 1
ITEM.weight = 2
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("A versatile pistol which is chambered in a common round. You'll find any imperial with this weapon.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(0, 200, 0),
	ang = Angle(0, 270, 0),
	fov = 12.05
}
