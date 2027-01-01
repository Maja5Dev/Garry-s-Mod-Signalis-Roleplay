ITEM.name = "SG-12 'Reisser'"
ITEM.description = "A 12-gauge semi-automatic shotgun designed for brutal close-quarters engagements. The 'Reisser' — Ripper — lives up to its name with rapid follow-up shots and devastating stopping power."
ITEM.model = "models/weapons/arc9/w_uplp_590.mdl"
ITEM.class = "arc9_sig_m590"
ITEM.weaponCategory = "primary"
ITEM.width = 5
ITEM.height = 2
ITEM.weight = 1.1
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("Rugged and reliable, it's the weapon of choice for breachers and assault units facing tight, unforgiving combat environments.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(-45.63, 1.13, -180),
	ang = Angle(-90, 0, 0),
	fov = 4.52
}
