ITEM.name = "Type-1010 '神槍手'"
ITEM.description = "A long ranged Imperial rifle. Known for its accuracy, the gun is chambered in 6.65x64mm."
ITEM.model = "models/weapons/arc9/w_uplp_sr25.mdl"
ITEM.class = "arc9_sig_sr25"
ITEM.weaponCategory = "primary"
ITEM.width = 6
ITEM.height = 2
ITEM.weight = 5
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("This modular semi-automatic rifle feels lightweight, and easy to handle. The richer Imperials Clans did everything to maximise the ergonomics of this weapon.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(4.21, 0.36, 703.32),
	ang = Angle(90, 180, 0),
	fov = 3.68
}
