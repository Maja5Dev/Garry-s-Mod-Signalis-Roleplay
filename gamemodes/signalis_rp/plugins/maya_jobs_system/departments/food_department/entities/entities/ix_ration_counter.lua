
ENT.Type = "anim"
ENT.Base = "ix_food_storage"
ENT.PrintName = "Ration Counter"
ENT.Category = "Signalis Food"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.powerKind = "machine"
ENT.powerDemand = 5
ENT.variant = "hydroponics"
ENT.storageKind = "counter"
ENT.sizeConfig = "foodCounterSize"
ENT.phrase = "foodCounter"
ENT.modelConfig = "foodCounterModel"

ENT.Variables = {
	{"Int", "Rotten", 0},
	{"Float", "Price", 25},
	{"Float", "Till", 0}
}

-- Everyone can look at it and buy something
function ENT:CanOperate(client, action)
	local plugin = ix.plugin.Get("food_department")

	if (action == nil or action == "buy") then
		return plugin:IsUsedHere(self) and client:GetCharacter() != nil
	end

	return plugin:IsUsedHere(self) and plugin:IsWorker(client)
end

if (SERVER) then
	function ENT:OnInitialized()
		scripted_ents.GetStored("ix_food_storage").t.OnInitialized(self)
		self:SetPrice(ix.config.Get("foodRationPrice"))
	end

	function ENT:GetRoomFor(uniqueID)
		if (!ix.plugin.Get("food_department").rations[uniqueID]) then
			return 0, "foodNotRation"
		end

		return scripted_ents.GetStored("ix_food_storage").t.GetRoomFor(self, uniqueID)
	end
else
	function ENT:GetStatus()
		if (!self:GetNetVar("powered", true)) then
			return L("powerOff")
		elseif (table.IsEmpty(self:GetNetVar("stock", {}))) then
			return L("foodStatusSoldOut")
		end

		return L("foodStatusPrice", ix.currency.Get(self:GetPrice()))
	end
end
