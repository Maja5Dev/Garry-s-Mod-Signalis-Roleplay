ITEM.name = "PG-24 'Schneeeule'"
ITEM.description = "Bolt action rifle with a bipod for patient people."
ITEM.model = "models/sig_ron/world/w_m24.mdl"
ITEM.class = "arc9_sig_ron_m24"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 6
ITEM.height = 2
ITEM.weight = 7
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Uses 7.62x55mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 17.16
}
