ITEM.name = "SF-14 'Büffel'"
ITEM.description = "Gas operated shotgun with a sliding stock."
ITEM.model = "models/sig_ron/world/w_m1014.mdl"
ITEM.class = "arc9_sig_ron_m1014"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 5
ITEM.height = 2
ITEM.weight = 4.5
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Uses 12 gauge ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 14.90
}
