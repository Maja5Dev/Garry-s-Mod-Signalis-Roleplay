ITEM.name = "SF-12L 'Ziege'"
ITEM.description = "Magazine-fed shotgun for bean bags, for very large crowds."
ITEM.model = "models/sig_ron/world/w_gen12_beanbag.mdl"
ITEM.class = "arc9_sig_ron_gen12_beanbag"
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
		panel:SetText("Uses 12 gauge ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 12.08
}
