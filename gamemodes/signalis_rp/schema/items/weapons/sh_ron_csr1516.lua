ITEM.name = "STG-16C 'Seeadler'"
ITEM.description = "Long barrel, light trigger and a small magazine for careful shooters."
ITEM.model = "models/sig_ron/world/w_csr1516.mdl"
ITEM.class = "arc9_sig_ron_csr1516"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 4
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
	fov = 11.04
}
