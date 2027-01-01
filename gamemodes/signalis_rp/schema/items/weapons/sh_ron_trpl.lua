ITEM.name = "RW-6 'Laubfrosch'"
ITEM.description = "Pistol for irritant balls, powered by a small gas cartridge."
ITEM.model = "models/sig_ron/world/w_trpl.mdl"
ITEM.class = "arc9_sig_ron_trpl"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "sidearm"
ITEM.width = 2
ITEM.height = 1
ITEM.weight = 1.5
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Uses irritant balls.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 5.51
}
