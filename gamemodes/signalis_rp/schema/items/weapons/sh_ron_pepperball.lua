ITEM.name = "RW-98 'Stinktier'"
ITEM.description = "Air powered launcher for irritant balls with a hopper on top."
ITEM.model = "models/sig_ron/world/w_pepperball.mdl"
ITEM.class = "arc9_sig_ron_pepperball"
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
		panel:SetText("Uses irritant balls.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 17.67
}
