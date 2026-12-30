local PLUGIN = PLUGIN

-- onSave gets the bodygroups that were changed, id = value
function PLUGIN:OpenBodygroupEditor(target, onSave)
	if (IsValid(self.editor)) then
		self.editor:Remove()
	end

	local frame = vgui.Create("DFrame")
	frame:SetTitle("Bodygroups of " .. target:Name())
	frame:SetSize(math.min(ScrW() * 0.8, 900), math.min(ScrH() * 0.8, 700))
	frame:Center()
	frame:MakePopup()
	self.editor = frame

	local changed = {}

	local model = frame:Add("DModelPanel")
	model:Dock(LEFT)
	model:SetWide(frame:GetWide() * 0.45)
	model:SetModel(target:GetModel(), target:GetSkin())
	model:SetFOV(40)
	model:SetCamPos(Vector(100, 0, 50))
	model:SetLookAt(Vector(0, 0, 38))

	-- turned with the mouse instead of spinning by itself
	model.angle = 0
	model.LayoutEntity = function(this, entity)
		if (this:IsDown()) then
			local x = gui.MouseX()
			this.angle = this.angle + (x - (this.lastX or x))
			this.lastX = x
		else
			this.lastX = nil
		end

		entity:SetAngles(Angle(0, this.angle, 0))
	end

	local save = frame:Add("DButton")
	save:Dock(BOTTOM)
	save:SetTall(32)
	save:SetText("Save")
	save.DoClick = function()
		if (IsValid(target) and !table.IsEmpty(changed)) then
			onSave(changed)
		end

		frame:Remove()
	end

	local scroll = frame:Add("DScrollPanel")
	scroll:Dock(FILL)
	scroll:DockMargin(8, 0, 0, 8)

	for _, group in ipairs(target:GetBodyGroups()) do
		local value = target:GetBodygroup(group.id)
		model.Entity:SetBodygroup(group.id, value)

		-- nothing to choose from
		if (group.num < 2) then continue end

		local slider = scroll:Add("DNumSlider")
		slider:Dock(TOP)
		slider:SetText(group.name)
		slider:SetMinMax(0, group.num - 1)
		slider:SetDecimals(0)
		slider:SetValue(value)
		slider.OnValueChanged = function(this, newValue)
			newValue = math.Round(newValue)
			changed[group.id] = newValue
			model.Entity:SetBodygroup(group.id, newValue)
		end
	end
end
