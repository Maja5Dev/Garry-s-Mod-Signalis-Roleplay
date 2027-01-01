ITEM.name = "Model CQ-7"
ITEM.description = "Nation-made sub-machine gun. It uses prototype high-penetrating pistol rounds"
ITEM.model = "models/weapons/arc9/w_uplp_mp7.mdl"
ITEM.class = "arc9_sig_mp7"
ITEM.weaponCategory = "primary"
ITEM.width = 2
ITEM.height = 2
ITEM.weight = 3.5
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("Chambered in 4.7x35mm rounds, this 950RPM sub-machinegun shreds Class 4 armor in close range.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(0, 200, 0),
	ang = Angle(0, 270, 0),
	fov = 12.05
}
