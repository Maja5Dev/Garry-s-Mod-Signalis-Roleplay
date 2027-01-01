ITEM.name = "KPK-51 'Devastator'"
ITEM.description = "A nation-made Light Machine Gun made for the Vinetan frontlines. Still used to this day for its reliability."
ITEM.model = "models/weapons/arc9/w_uplp_pkm.mdl"
ITEM.class = "arc9_sig_pkm"
ITEM.weaponCategory = "primary"
ITEM.width = 4
ITEM.height = 3
ITEM.weight = 17
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("A 7.62x51mm LMG with devastating capabilities in the hands of those who can wield it.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(-200, 0, 0),
	ang = Angle(0, 0, 0),
	fov = 18.92
}
