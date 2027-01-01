ITEM.name = "STG-95 'Fischadler'"
ITEM.description = "Bullpup rifle with a carry handle that hides the charging lever."
ITEM.model = "models/sig_ron/world/w_qbz.mdl"
ITEM.class = "arc9_sig_ron_qbz"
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
		panel:SetText("Uses 6.5x55mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 10.21
}
