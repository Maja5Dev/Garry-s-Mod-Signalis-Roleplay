PLUGIN.name = "Weight"
PLUGIN.author = "Vex"
PLUGIN.description = "Allows for weight to be added to items."

ix.weight = ix.weight or {}

ix.lang.AddTable("english", {
	optImperial = "Use Imperial units",
})

ix.config.Add("maxWeight", 20, "The maximum weight in Kilograms someone can carry in their inventory.", nil, {
	data = {min = 1, max = 100},
	category = "Weight"
})

ix.config.Add("maxOverWeight", 10, "The maximum amount of weight in Kilograms they can go over their weight limit, this should be less than maxWeight to prevent issues.", nil, {
	data = {min = 1, max = 100},
	category = "Weight"
})

ix.config.Add("overWeightSpeed", 0.6, "How fast someone moves who carries as much overweight as they can (0.6 is 60%), less overweight slows them down less. 1 turns it off.", nil, {
	data = {min = 0.1, max = 1, decimals = 2},
	category = "Weight"
})

ix.util.Include("sh_meta.lua")
ix.util.Include("sv_plugin.lua")

function ix.weight.WeightString(weight, imperial)
	if (imperial) then
		if (weight < 0.453592) then -- Filthy imperial system; Why do I allow their backwards thinking?
			return math.Round(weight * 35.274, 2).." oz"
		else
			return math.Round(weight * 2.20462, 2).." lbs"
		end
	else
		if (weight < 1) then -- The superior units of measurement.
			return math.Round(weight * 1000, 2).." g"
		else
			return math.Round(weight, 2).." kg"
		end
	end
end

function ix.weight.BaseWeight(character)
	local base = ix.config.Get("maxWeight", 30)

	local class = ix.class.GetClass(character.vars.class)
	
	if class and class.add_max_weight then
		base = base + class.add_max_weight
	end

	-- from the traits plugin
	if character.GetTraitBonus then
		base = base + character:GetTraitBonus("carry")
	end

	return math.max(base, 1)
end

function ix.weight.CanCarry(weight, carry, character) -- Calculate if you are able to carry something.
	local max = ix.weight.BaseWeight(character) + ix.config.Get("maxOverWeight", 20)



	return (weight + carry) <= max
end

-- multiplies like the healing system does, so both work at once
function PLUGIN:SetupMove(client, mv)
	local character = client:GetCharacter()
	if (!character or client:GetMoveType() == MOVETYPE_NOCLIP) then return end

	local over = character:GetData("carry", 0) - ix.weight.BaseWeight(character)
	if (over <= 0) then return end

	local fraction = math.min(over / ix.config.Get("maxOverWeight", 10), 1)
	local mul = Lerp(fraction, 1, ix.config.Get("overWeightSpeed", 0.6))

	mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * mul)
	mv:SetMaxSpeed(mv:GetMaxSpeed() * mul)
end

if (CLIENT) then
	ix.option.Add("imperial", ix.type.bool, false, {
		category = "Weight"
	})

	-- a bar made of small blocks, like the bars of the HUD
	local function drawSegments(fraction, w, color)
		local filled = (w - 8) * fraction

		surface.SetDrawColor(color)

		for x = 0, filled - 1, 6 do
			surface.DrawRect(4 + x, 4, math.min(4, filled - x), ix.util.UIScale(24) - 8)
		end
	end

	function PLUGIN:PopulateItemTooltip(tooltip, item)
		local weight = item:GetWeight()

		if (weight) then
			local row = tooltip:AddRowAfter("description", "weight")
				row:SetText(ix.weight.WeightString(weight, ix.option.Get("imperial", false)))
				row:SetExpensiveShadow(1, color_black)
				row:SizeToContents()
		end
	end

	hook.Add("CreateMenuButtons", "ixInventory", function(tabs) -- We use the same special ID because the idea is to completely override it.
		if (hook.Run("CanPlayerViewInventory") == false) then
			return
		end

		tabs["inv"] = {
			bDefault = true,
			Create = function(info, container)
				local canvas = container:Add("DTileLayout")
				local canvasLayout = canvas.PerformLayout
				canvas.PerformLayout = nil -- we'll layout after we add the panels instead of each time one is added
				canvas:SetBorder(0)
				canvas:SetSpaceX(2)
				canvas:SetSpaceY(2)
				canvas:Dock(FILL)

				ix.gui.menuInventoryContainer = canvas

				local panel = canvas:Add("ixInventory")
				panel:SetPos(0, 0)
				panel:SetDraggable(false)
				panel:SetSizable(false)
				panel:SetTitle(nil)
				panel.bNoBackgroundBlur = true
				panel.childPanels = {}

				local inventory = LocalPlayer():GetCharacter():GetInventory()

				if (inventory) then
					panel:SetInventory(inventory)
				end

				ix.gui.inv1 = panel

				if (ix.option.Get("openBags", true)) then
					for _, v in pairs(inventory:GetItems()) do
						if (!v.isBag) then
							continue
						end

						v.functions.View.OnClick(v)
					end
				end

				local character = LocalPlayer():GetCharacter()
				local carry = character:GetData("carry", 0)
				local color = ix.config.Get("color")
				local maxWeight = ix.weight.BaseWeight(character)

				local w, h = panel:GetSize()

				local barHeight = ix.util.UIScale(24)

				panel:SetTall(h + barHeight)

				w = w - 10

				local weight = panel:Add("DPanel")
					weight:SetPos(5, h - 4)
					weight:SetSize(w, barHeight)
					weight.Paint = function(self, w, h)
						Schema.ui.DrawBox(0, 0, w, h, Schema.ui.black, Schema.ui.line, 6)
					end
					local bar = weight:Add("DPanel")
						bar:SetSize(w, barHeight)
						bar.Paint = function(self)
							drawSegments(math.min(carry / maxWeight, 1), w, color)
						end
					local barO = weight:Add("DPanel")
						barO:SetSize(w, barHeight)
						barO.Paint = function(self)
							-- blinks, because it slows you down
							if (carry > maxWeight and RealTime() % 1 < 0.6) then
								drawSegments(math.min((carry - maxWeight) / maxWeight, 1), w, Schema.ui.white)
							end
						end
					local barT = weight:Add("DLabel")
						barT:SetSize(w, barHeight)
						barT:SetFont("ixSmallFont")
						barT:SetContentAlignment(5)
						barT:SetTextColor(Schema.ui.white)
						barT:SetExpensiveShadow(1, color_black)
						barT.Paint = function(self, w, h)
							local textWidth = self:GetContentSize() + 12

							surface.SetDrawColor(Schema.ui.black)
							surface.DrawRect((w - textWidth) * 0.5, 3, textWidth, h - 6)
						end
						local lastCarry, bLastImperial

						barT.Think = function()
							local bImperial = ix.option.Get("imperial", false)

							carry = character:GetData("carry", 0)

							if (carry == lastCarry and bImperial == bLastImperial) then return end

							lastCarry, bLastImperial = carry, bImperial

							if (bImperial) then
								barT:SetText(math.Round(carry * 2.20462, 2).." lbs / "..math.Round(maxWeight * 2.20462, 2).." lbs")
							else
								barT:SetText(math.Round(carry, 2).." kg / "..maxWeight.." kg")
							end
						end

				canvas.PerformLayout = canvasLayout
				canvas:Layout()
			end
		}
	end)
end
