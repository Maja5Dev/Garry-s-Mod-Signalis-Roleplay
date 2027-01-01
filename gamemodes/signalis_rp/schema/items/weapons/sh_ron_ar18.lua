ITEM.name = "STG-18A 'Rotkehlchen'"
ITEM.description = "Simple rifle made of sheet metal, so any workshop could build it."
ITEM.model = "models/sig_ron/world/w_ar18.mdl"
ITEM.class = "arc9_sig_ron_ar18"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 5
ITEM.height = 2
ITEM.weight = 4
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Uses 5.56x45mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 15.31
}
