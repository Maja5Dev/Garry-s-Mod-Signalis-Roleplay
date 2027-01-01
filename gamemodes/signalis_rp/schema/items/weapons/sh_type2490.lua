ITEM.name = "Type-2490 '快速地'"
ITEM.description = "An imperial-made Light Machine Gun made for the Vinetan frontlines. Still in service by the Imperial Navy."
ITEM.model = "models/weapons/arc9/w_uplp_m249.mdl"
ITEM.class = "arc9_sig_m249"
ITEM.weaponCategory = "primary"
ITEM.width = 4
ITEM.height = 3
ITEM.weight = 15
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("A 6.65mm Imperial LMG that shoots way too fast for its size.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(-200, 0, 0),
	ang = Angle(0, 0, 0),
	fov = 18.92
}
