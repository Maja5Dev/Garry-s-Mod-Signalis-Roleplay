ITEM.name = "Type-2009 '姆喬尼爾'"
ITEM.description = "A brand new Type-2009 semi-automatic sniper rifle. Known for its deadly accuracy and heavy penetrating round, it's a rare gem used by rich Imperial Clans."
ITEM.model = "models/weapons/arc9/w_uplp_mjolnir.mdl"
ITEM.class = "arc9_sig_auerhahn"
ITEM.weaponCategory = "primary"
ITEM.width = 5
ITEM.height = 2
ITEM.weight = 8
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("This semi-automatic sniper rifle is chambered in .368IM rounds. The recoil could rip your entire arm off.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(4.21, 0.36, 703.32),
	ang = Angle(90, 180, 0),
	fov = 3.68
}
