ITEM.name = "MP-90 'Assel'"
ITEM.description = "Fifty rounds lie flat on top of it. Looks strange, handles well."
ITEM.model = "models/sig_ron/world/w_p90.mdl"
ITEM.class = "arc9_sig_ron_p90"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 3
ITEM.height = 2
ITEM.weight = 3
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Uses 6.5x55mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 6.19
}
