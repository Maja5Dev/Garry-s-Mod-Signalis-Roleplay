ITEM.name = "Type-93 'Faust'"
ITEM.description = "A battle-tested Nation rifle, the Type-93 has carved its legacy across the Vinetan battlefield, often pried from the hands of fallen soldiers and repurposed for war."
ITEM.model = "models/weapons/arc9/w_uplp_fal.mdl"
ITEM.class = "arc9_sig_fal"
ITEM.weaponCategory = "primary"
ITEM.width = 5
ITEM.height = 2
ITEM.weight = 5.1
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("Chambered in 7.62×51mm, it delivers devastating stopping power, making it a prized weapon for those who can wield it.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(0, 200, 0),
	ang = Angle(0, 270, 0),
	fov = 12.05
}
