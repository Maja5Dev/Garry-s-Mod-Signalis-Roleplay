ITEM.name = "MG-49 'Pelikan'"
ITEM.description = "Belt-fed support weapon. The box under it is half of its weight."
ITEM.model = "models/sig_ron/world/w_m249.mdl"
ITEM.class = "arc9_sig_ron_m249"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 4
ITEM.height = 3
ITEM.weight = 12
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
	fov = 9.92
}
