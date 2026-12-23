
ITEM.name = "Cable Reel"
ITEM.model = Model("models/cable reel/cable reel.mdl")
ITEM.description = "A spool of electrical cable with an outer rubber sheath."

ITEM.width = 2
ITEM.height = 2

ITEM.weight = 2

-- Metres of cable on a new reel, laying wires in the electrical department uses it up
ITEM.cableLength = 50

function ITEM:GetDescription()
	return self.description .. "\nCable left: " .. self:GetData("cable", self.cableLength) .. " m"
end
