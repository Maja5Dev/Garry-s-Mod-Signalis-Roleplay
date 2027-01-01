ITEM.name = "MP-45K 'Zikade'"
ITEM.description = "Its bolt moves downwards, which keeps the muzzle calm at a very high fire rate."
ITEM.model = "models/sig_ron/world/w_kriss_vector.mdl"
ITEM.class = "arc9_sig_ron_kriss_vector"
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
		panel:SetText("Uses 10mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 12.34
}
