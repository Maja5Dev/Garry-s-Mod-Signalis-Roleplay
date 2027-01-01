ITEM.name = "MP-5S 'Motte'"
ITEM.description = "Its barrel is wrapped in a silencer. Mostly seen where nobody should see it."
ITEM.model = "models/sig_ron/world/w_mp5sd6.mdl"
ITEM.class = "arc9_sig_ron_mp5sd6"
ITEM.category = "Ready or Not Weapons"
ITEM.weaponCategory = "primary"
ITEM.width = 5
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
	fov = 12.53
}
