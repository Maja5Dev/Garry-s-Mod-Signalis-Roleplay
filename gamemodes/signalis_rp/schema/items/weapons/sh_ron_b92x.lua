ITEM.name = "P-92X 'Star'"
ITEM.description = "Heavy-framed sidearm of the Protektor academies, with a rail for lights."
ITEM.model = "models/sig_ron/world/w_b92x.mdl"
ITEM.class = "arc9_sig_ron_b92x"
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
		panel:SetText("Uses 9x17mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 4.81
}
