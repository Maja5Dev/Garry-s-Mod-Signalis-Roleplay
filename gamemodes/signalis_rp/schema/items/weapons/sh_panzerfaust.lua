ITEM.name = "Panzerfaust Launcher"
ITEM.description = "An Anti-Panzer ballistic launcher meant to take down SAPR unit or tanks on the battle field."
ITEM.model = "models/weapons/arc9/w_uplp_panzerfaust.mdl"
ITEM.class = "arc9_sig_skorpion"
ITEM.weaponCategory = "primary"
ITEM.width = 6
ITEM.height = 2
ITEM.weight = 10
ITEM.exRender = true
ITEM.bDropOnDeath = true

if (CLIENT) then
    function ITEM:PopulateTooltip(tooltip)
        local panel = tooltip:AddRowAfter("name", "ammo")
        panel:SetBackgroundColor(Color(102, 0, 0))
        panel:SetText("These heavy-duty rockets make sure the job gets done.")
        panel:SizeToContents()
    end
end

ITEM.iconCam = {
	pos = Vector(-200, 0, 0),
	ang = Angle(0, 0, 0),
	fov = 18.92
}
