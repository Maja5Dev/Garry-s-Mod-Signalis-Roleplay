
ENT.Type = "anim"
ENT.Base = "ix_supply_base"
ENT.PrintName = "Supply Crate"
ENT.Category = "Signalis Supply"
ENT.Spawnable = false -- arrives at a delivery point once it was ordered
ENT.AdminOnly = true

ENT.bMovable = true
ENT.phrase = "supplyCrate"
ENT.modelConfig = "supplyCrateModel"
ENT.refusePhrase = "supplyNotYours"

ENT.Variables = {
	{"String", "Entry", ""},
	{"String", "Department", ""}
}

-- The department it's meant for can unpack it, everything else is up to Supply
function ENT:CanOperate(client, action)
	local plugin = ix.plugin.Get("supply_department")

	if (plugin:IsWorker(client)) then
		return true
	end

	return (action == nil or action == "take" or action == "takeAll") and self:GetDepartment() != ""
		and plugin:GetDepartmentOf(client) == self:GetDepartment()
end

if (SERVER) then
	local MASS = 30

	function ENT:OnInitialized()
		self.contents = {}

		local physics = self:GetPhysicsObject()

		if (IsValid(physics)) then
			physics:SetMass(MASS)
			physics:EnableMotion(true)
			physics:Wake()
		end
	end

	-- A list of {item ID, amount}
	function ENT:SetContents(contents)
		self.contents = contents
		self:SetNetVar("contents", contents)
	end

	-- self.BaseClass would call itself forever from entities based on this one, and baseclass.Get can be empty
	function ENT:GetSavedValues()
		local values = scripted_ents.GetStored("ix_power_base").t.GetSavedValues(self)
		values.contents = self.contents

		return values
	end

	function ENT:LoadSavedValues(values)
		scripted_ents.GetStored("ix_power_base").t.LoadSavedValues(self, values)

		local contents = {}

		-- Items may have been removed from the schema since
		for _, info in ipairs(values.contents or {}) do
			if (ix.item.list[info[1]]) then
				contents[#contents + 1] = info
			end
		end

		self:SetContents(contents)
	end
else
	function ENT:OnPopulateEntityInfo(tooltip)
		local plugin = ix.plugin.Get("supply_department")
		local entry = plugin.entries[self:GetEntry()]

		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(self:GetLabel() != "" and self:GetLabel() or entry and entry.name or L(self.phrase))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L(self.phrase .. "Desc"))
		description:SizeToContents()

		local status = tooltip:AddRow("status")
		status:SetText(L("supplyFor", plugin:GetDepartmentName(self:GetDepartment()) or L("supplyNobody")))
		status:SizeToContents()
	end
end
