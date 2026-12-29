
ITEM.name = "Suture kit"
ITEM.model = Model("models/signalis_rp/surgicalkit.mdl")
ITEM.description = "Curved needles and sterile thread. Closes cuts for good and stops gunshot wounds from bleeding."
ITEM.skin = 0

ITEM.weight = 0.3

ITEM.category = "Medical"
ITEM.price = 45
ITEM.addHealth = 5
ITEM.applySound = "items/medshot4.wav"

-- no use without a wound to sew
ITEM.onlyTreats = true

-- how many treatments it lasts for
ITEM.maxUses = 4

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
