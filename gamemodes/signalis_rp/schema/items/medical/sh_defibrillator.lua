
ITEM.name = "Defibrillator"
ITEM.model = Model("models/signalis_rp/defib.mdl")
ITEM.description = "A portable defibrillator in a hard case. It can get someone who has collapsed back on their feet, but it does not treat their wounds."
ITEM.skin = 0

ITEM.width = 2
ITEM.height = 2

ITEM.weight = 3

ITEM.category = "Medical"
ITEM.price = 200
ITEM.addHealth = 0

-- how many shocks a set of batteries lasts for
ITEM.maxUses = 3

function ITEM:GetName()
	return self.name
end

function ITEM:GetDescription()
	return self.description .. "\nCharges left: " .. (self:GetData("empty") and 0 or self:GetData("uses", self.maxUses))
end

-- "empty" keeps it out of the treatment list until it gets new batteries
function ITEM:UseUp()
	local uses = self:GetData("uses", self.maxUses) - 1
	local owner = self:GetOwner()

	if IsValid(owner) then
		owner:EmitSound("ambient/energy/zap1.wav", 65)
	end

	if uses > 0 then
		self:SetData("uses", uses)
	else
		self:SetData("empty", true)
	end
end

-- it only works on someone else, through the health view
ITEM.functions.Apply = {
	OnRun = function(item)
		return false
	end,
	OnCanRun = function(item)
		return false
	end
}

ITEM.functions.ReplaceBatteries = {
	name = "Replace batteries",
	icon = "icon16/lightning.png",
	OnRun = function(item)
		local client = item.player
		local batteries = client:GetCharacter():GetInventory():HasItem("batteries")

		if batteries then
			batteries:Remove()

			item:SetData("uses", nil)
			item:SetData("empty", nil)

			client:EmitSound("items/suitchargeok1.wav", 55)
		end

		return false
	end,
	OnCanRun = function(item)
		local client = item.player

		return !IsValid(item.entity) and item:GetData("empty") and IsValid(client)
			and client:GetCharacter():GetInventory():HasItem("batteries") != false
	end
}
