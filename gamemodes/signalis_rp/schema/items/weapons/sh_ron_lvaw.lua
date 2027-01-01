ITEM.name = "STG-8S 'Nachtigall'"
ITEM.description = "Silenced rifle with heavy, slow rounds. Quieter than the boots of the one using it."
ITEM.model = "models/sig_ron/world/w_lvaw.mdl"
ITEM.class = "arc9_sig_ron_lvaw"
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
		panel:SetText("Uses 8mm ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 12.72
}
