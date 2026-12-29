
ITEM.name = "Gun cleaning kit"
ITEM.model = Model("models/gen cleaning kit/gen cleaning kit.mdl")
ITEM.description = "Brushes, patches and a small bottle of oil. Repairs guns."
ITEM.skin = 0

ITEM.weight = 0.5

-- how many repairs it lasts for, see the item condition plugin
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
