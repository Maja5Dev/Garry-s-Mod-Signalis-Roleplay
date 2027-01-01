ITEM.name = "Model-17"
ITEM.description = "A marksman rifle of the Eusan Nation. Highly accurate."
ITEM.model = "models/weapons/arc9/w_uplp_scar.mdl"
ITEM.class = "arc9_sig_scar"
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
        panel:SetText("A 7.62x51mm rifle that can shoot fully automatically at far distances.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(-200, 0, 0),
	ang = Angle(0, 0, 0),
	fov = 18.92
}
