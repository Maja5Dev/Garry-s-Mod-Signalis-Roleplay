ITEM.name = "BW-5 Nitro Express Rifle"
ITEM.description = "A large-bore double-barreled hunting rifle. Fires armor-piercing 16mm 'Nitro Express' ammunition."
ITEM.model = "models/weapons/signalis/w_signalis_rifle.mdl"
ITEM.class = "arc9_sig_bw5"
ITEM.weaponCategory = "primary"
ITEM.width = 5
ITEM.height = 1
ITEM.weight = 7
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("The recoil feels strong enough to break your shoulder.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(-200, 0, 0),
	ang = Angle(0, 0, 0),
	fov = 18.92
}
