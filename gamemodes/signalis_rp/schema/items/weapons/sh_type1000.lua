ITEM.name = "Type-1000 '蘋果'"
ITEM.description = "A cheap imperial-made sub-machine gun made for their police forces."
ITEM.model = "models/weapons/arc9/w_uplp_mac11.mdl"
ITEM.class = "arc9_sig_mac"
ITEM.weaponCategory = "primary"
ITEM.width = 2
ITEM.height = 2
ITEM.weight = 3
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("A 10mm Imperial SMG that also shoots way too fast for its size.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(-200, 0, 0),
	ang = Angle(0, 0, 0),
	fov = 18.92
}
