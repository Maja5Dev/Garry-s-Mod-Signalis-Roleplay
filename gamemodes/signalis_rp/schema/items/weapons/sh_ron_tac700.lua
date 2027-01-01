ITEM.name = "RW-7 'Kugelfisch'"
ITEM.description = "Launcher for irritant balls that fires in bursts."
ITEM.model = "models/sig_ron/world/w_tac700.mdl"
ITEM.class = "arc9_sig_ron_tac700"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 3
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
	fov = 8.36
}
