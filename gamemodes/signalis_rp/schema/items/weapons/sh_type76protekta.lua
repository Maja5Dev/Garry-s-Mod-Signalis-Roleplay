ITEM.name = "Type-76 'Protekta'"
ITEM.description = "A next generation combat pistol, the Type-76 'Protekta' is the standard pistol for the Protektor Special Operations Unit"
ITEM.model = "models/weapons/arc9/w_uplp_usp.mdl"
ITEM.class = "arc9_sig_usp"
ITEM.weaponCategory = "secondary"
ITEM.width = 2
ITEM.height = 1
ITEM.weight = 2
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("Chambered in .47 KCP, it delivers devastating stopping power. Extremely ergonomic.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(0, 200, 0),
	ang = Angle(0, 270, 0),
	fov = 12.05
}
