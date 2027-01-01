ITEM.name = "MP-63 'Heuschrecke'"
ITEM.description = "Slow firing gun with a folding wire stock. Old, but easy to control."
ITEM.model = "models/sig_ron/world/w_mpl.mdl"
ITEM.class = "arc9_sig_ron_mpl"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 4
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
	fov = 11.83
}
