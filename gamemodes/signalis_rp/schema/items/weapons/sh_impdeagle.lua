ITEM.name = ".55 AE 'Sand Crane'"
ITEM.description = "A large caliber handcannon, the Sand Crane is a monstrous Pistol used by Imperial military Officers."
ITEM.model = "models/weapons/arc9/w_uplp_deagle.mdl"
ITEM.class = "arc9_sig_greif"
ITEM.weaponCategory = "secondary"
ITEM.width = 2
ITEM.height = 2
ITEM.weight = 4
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("This handcannon feels too heavy to use. Not very ergonomic, but can definitely take down a Vinetan Bull, if they still existed to this day.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(0, 200, 0),
	ang = Angle(0, 270, 0),
	fov = 12.05
}
