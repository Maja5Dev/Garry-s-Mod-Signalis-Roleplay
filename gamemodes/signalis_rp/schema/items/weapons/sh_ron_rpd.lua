ITEM.name = "MG-44 'Krokodil'"
ITEM.description = "Old machine gun with a drum and wooden furniture."
ITEM.model = "models/sig_ron/world/w_rpd.mdl"
ITEM.class = "arc9_sig_ron_rpd"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 5
ITEM.height = 3
ITEM.weight = 12
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Uses 7.62x55mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 13.22
}
