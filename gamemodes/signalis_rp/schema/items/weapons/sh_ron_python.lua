ITEM.name = "R-6 'Kreuzotter'"
ITEM.description = "Six rounds, a heavy trigger and a lot of noise."
ITEM.model = "models/sig_ron/world/w_python.mdl"
ITEM.class = "arc9_sig_ron_python"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "secondary"
ITEM.width = 2
ITEM.height = 1
ITEM.weight = 2.5
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Uses .357 ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 3.62
}
