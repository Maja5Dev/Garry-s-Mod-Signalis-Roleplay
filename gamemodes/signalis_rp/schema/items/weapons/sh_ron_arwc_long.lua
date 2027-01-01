ITEM.name = "STG-300L 'Graureiher'"
ITEM.description = "The longer version of the STG-300, for open ground."
ITEM.model = "models/sig_ron/world/w_arwc_long.mdl"
ITEM.class = "arc9_sig_ron_arwc_long"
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
	fov = 12.34
}
