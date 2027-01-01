ITEM.name = "SF-59D 'Glühwurm'"
ITEM.description = "Fires shells that only make light and noise, enough to stop a crowd."
ITEM.model = "models/sig_ron/world/w_m590_flashthunder.mdl"
ITEM.class = "arc9_sig_ron_m590_flashthunder"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 6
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
	fov = 16.25
}
