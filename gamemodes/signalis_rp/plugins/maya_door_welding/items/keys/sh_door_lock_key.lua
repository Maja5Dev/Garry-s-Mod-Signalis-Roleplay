ITEM.name = "Door lock key"
ITEM.description = "A key to a door lock, with the number of the lock stamped on it."

ITEM.weight = 0.1

function ITEM:GetDescription()
	return self.description .. "\nNumber: " .. self:GetData("lockID", "none")
end
