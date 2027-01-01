ITEM.name = "EL-26 'Zitterrochen'"
ITEM.description = "Old electroshock pistol, one cartridge at a time."
ITEM.model = "models/sig_ron/world/w_taser_m26.mdl"
ITEM.class = "arc9_sig_ron_taser_m26"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "sidearm"
ITEM.width = 2
ITEM.height = 1
ITEM.weight = 1.5
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Uses stun ammo.")
		panel:SizeToContents()
	end
end

ITEM.iconCam = {
	pos = Vector(0, -200, 0),
	ang = Angle(0, 90, 0),
	fov = 4.55
}
