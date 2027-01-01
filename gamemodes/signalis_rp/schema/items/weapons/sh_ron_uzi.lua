ITEM.name = "MP-21 'Zecke'"
ITEM.description = "Magazine in the grip, bolt around the barrel. Short and dependable."
ITEM.model = "models/sig_ron/world/w_uzi.mdl"
ITEM.class = "arc9_sig_ron_uzi"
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
		panel:SetText("Uses 9x17mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 6.86
}
