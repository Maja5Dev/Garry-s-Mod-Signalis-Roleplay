
ENT.Type = "anim"
ENT.Base = "ix_wage_terminal"
ENT.PrintName = "Payroll Management Terminal"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true

if (SERVER) then
	function ENT:Initialize()
		self.savedModel = self.savedModel or ix.config.Get("wagePersonnelTerminalModel")
		self.BaseClass.Initialize(self)
	end

	function ENT:Use(activator)
		ix.plugin.Get("kanade_wages"):OpenPersonnelTerminal(activator, self)
	end
else
	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText(L("wagePersonnelTerminal"))
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(L("wagePersonnelTerminalDesc"))
		description:SizeToContents()
	end
end
