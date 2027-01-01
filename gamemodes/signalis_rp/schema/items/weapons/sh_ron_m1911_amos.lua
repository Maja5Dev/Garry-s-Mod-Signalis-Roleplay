ITEM.name = "P-11V 'Gimpel'"
ITEM.description = "Rebuilt by its owner so many times that the serial number means nothing anymore."
ITEM.model = "models/sig_ron/world/w_m1911_amos.mdl"
ITEM.class = "arc9_sig_ron_m1911_amos"
ITEM.category = "Ready or Not Weapons"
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
		panel:SetText("Uses 10mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 4.55
}
