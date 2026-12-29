
ITEM.name = "Surgical kit"
ITEM.model = Model("models/signalis_rp/surgicalkit.mdl")
ITEM.description = "A case of sterile surgical instruments, for wounds a bandage can no longer help with."
ITEM.skin = 0

ITEM.width = 2
ITEM.height = 1

ITEM.weight = 1

ITEM.category = "Medical"
ITEM.price = 120
ITEM.addHealth = 20
ITEM.applySound = "items/medshot4.wav"

-- how many treatments it lasts for
ITEM.maxUses = 3

function ITEM:GetDescription()
	return self.description .. "\nUses left: " .. self:GetData("uses", self.maxUses)
end

function ITEM:UseUp()
	local uses = self:GetData("uses", self.maxUses) - 1

	if uses > 0 then
		self:SetData("uses", uses)
	else
		self:Remove()
	end
end
