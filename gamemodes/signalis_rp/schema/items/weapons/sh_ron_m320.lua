ITEM.name = "GP-32 'Kröte'"
ITEM.description = "Single shot launcher for 40mm grenades."
ITEM.model = "models/sig_ron/world/w_m320.mdl"
ITEM.class = "arc9_sig_ron_m320"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 3
ITEM.height = 2
ITEM.weight = 6
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Uses grenade ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 8.04
}
