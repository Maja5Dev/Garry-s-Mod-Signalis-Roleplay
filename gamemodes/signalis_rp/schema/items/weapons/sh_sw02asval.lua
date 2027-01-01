ITEM.name = "SW-02 Leiche"
ITEM.description = "Developed by the Nation for their elite Protektor Special Operations Units, the SW-02 is a deadly silent weapon with exceptional precision."
ITEM.model = "models/weapons/arc9/w_uplp_asval.mdl"
ITEM.class = "arc9_sig_asval"
ITEM.weaponCategory = "primary"
ITEM.width = 4
ITEM.height = 2
ITEM.weight = 6.5
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("Chambered in 9×39mm SP-6, it delivers devastating damage, capable of taking down most targets in under three shots. A rare and highly coveted piece of technology, the SW-02 is a shadow on the battlefield—lethal and unseen.")
        panel:SizeToContents()
    end
end
