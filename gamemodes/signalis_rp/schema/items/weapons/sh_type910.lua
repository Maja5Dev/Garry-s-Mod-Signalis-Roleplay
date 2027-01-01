ITEM.name = "Type-910 '破碎機'"
ITEM.description = "A next-gen Imperial service rifle known for brutal reliability under failing conditions. Chambered in 6.65x64mm - it's favored by high-tier response Imperial Replikas."
ITEM.model = "models/weapons/arc9/w_uplp_ar57.mdl"
ITEM.class = "arc9_sig_ar57"
ITEM.weaponCategory = "primary"
ITEM.width = 5
ITEM.height = 2
ITEM.weight = 5
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("The 'Brecher' - Breaker, excels in modular adaptability and relentless pressure.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(4.21, 0.36, 703.32),
	ang = Angle(90, 180, 0),
	fov = 3.68
}
