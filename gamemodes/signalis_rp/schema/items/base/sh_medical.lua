
ITEM.name = "Medical Base"
ITEM.model = "models/eternalis/items/medical/bandage.mdl"
ITEM.width = 1
ITEM.height = 1
ITEM.category = "Medical"
ITEM.description = "Base medical item"

ITEM.addHealth = 50
ITEM.applySound = "items/medshot4.wav"
ITEM.replikaOnly = false

-- sanity it gives back, needs the sanity plugin
ITEM.addSanity = 0
-- whether low sanity alone is enough of a reason to use it
ITEM.sanityMedicine = false

-- whether it needs a health status to treat, low health alone isn't enough
ITEM.onlyTreats = false

-- bottles with a label that can be peeled off or swapped for another medicine's,
-- the label only changes what it looks like, what's inside still decides what it does
ITEM.labelable = false

-- models with cover, label and pills bodygroups (after the body), so peeled and empty bottles show it
local bottleModels = {
	["models/eternalis/items/medical/medication.mdl"] = true
}

-- "label" data: nil = its own label, false = peeled off, a uniqueID = pretends to be that item
local function GetLabelItem(item)
	local label = item:GetData("label")

	return label and ix.item.list[label]
end

-- the label stuck on it decides which skin shows
function ITEM:GetSkin()
	local labelItem = GetLabelItem(self)

	if labelItem and labelItem.model == self.model then
		return labelItem.skin or 0
	end

	return self.skin or 0
end

function ITEM:GetBodygroups()
	if !bottleModels[self.model] then
		return self.bodygroups
	end

	-- body, cover, label, pills: 1 hides it
	return "00" .. (self:GetData("label") == false and "1" or "0") .. (self:GetData("empty") and "1" or "0")
end

-- whether it's sanity medicine and client has sanity to get back
function ITEM:HelpsSanity(client)
	local sanity = self.sanityMedicine and client.GetSanity and client:GetSanity()

	return isnumber(sanity) and sanity < 100
end

function ITEM:RestoreSanity(client)
	if self.addSanity > 0 and client.AddSanity then
		client:AddSanity(self.addSanity)
	end
end

-- bottles stay behind empty, everything else gets used up
function ITEM:UseUp()
	if self.labelable then
		self:SetData("empty", true)
	else
		self:Remove()
	end
end

if CLIENT then
	-- icons are made when the inventory opens, redo it when the label or pills change
	function ITEM:PaintOver(item, w, h)
		local skin, bodygroups = item:GetSkin(), item:GetBodygroups()

		if self.medicalSkin == nil then
			self.medicalSkin, self.medicalBodygroups = skin, bodygroups
		elseif self.medicalSkin != skin or self.medicalBodygroups != bodygroups then
			self.medicalSkin, self.medicalBodygroups = skin, bodygroups
			self:SetModel(item:GetModel(), skin, bodygroups)
		end
	end
end

function ITEM:GetName()
	local name

	if self:GetData("label") == false then
		name = CLIENT and L("medicalUnlabeled") or "Unlabeled bottle"
	else
		name = (GetLabelItem(self) or self).name
		name = CLIENT and L(name) or name
	end

	if self:GetData("empty") then
		return CLIENT and L("medicalEmpty", name) or name .. " (empty)"
	end

	return name
end

function ITEM:GetDescription()
	if self:GetData("empty") then
		return L("medicalEmptyDesc")
	end

	if self:GetData("label") == false then
		return L("medicalUnlabeledDesc")
	end

	return L((GetLabelItem(self) or self).description or "noDesc")
end

ITEM.functions.PeelLabel = {
	name = "medicalPeelLabel",
	tip = "medicalPeelLabelTip",
	icon = "icon16/tag_blue_delete.png",
	OnRun = function(item)
		local client = item.player

		ix.log.AddRaw(client:Name() .. " peeled the label off " .. item:GetName() .. " (" .. item.uniqueID .. ")")
		item:SetData("label", false)

		return false
	end,
	OnCanRun = function(item)
		return item.labelable and !IsValid(item.entity) and item:GetData("label") != false
	end
}

ITEM.functions.ChangeLabel = {
	name = "medicalChangeLabel",
	tip = "medicalChangeLabelTip",
	icon = "icon16/tag_blue_edit.png",
	isMulti = true,
	multiOptions = function(item, client)
		local options = {}

		for uniqueID, v in SortedPairsByMemberValue(ix.item.list, "name") do
			-- a label off a different kind of bottle wouldn't fit
			if v.labelable and v.model == item.model and v.name != item:GetName() then
				table.insert(options, {name = v.name, data = {label = uniqueID}})
			end
		end

		return options
	end,
	OnRun = function(item, data)
		local client = item.player
		local labelItem = data and ix.item.list[data.label]

		-- clicking the menu itself sends no label
		if !labelItem or !labelItem.labelable then return false end

		ix.log.AddRaw(client:Name() .. " relabeled " .. item:GetName() .. " (" .. item.uniqueID .. ") as " .. labelItem.name)

		-- putting its own label back makes it honest again
		item:SetData("label", data.label != item.uniqueID and data.label or nil)

		return false
	end,
	OnCanRun = function(item)
		return item.labelable and !IsValid(item.entity)
	end
}

-- empty bottles of the same kind in the same inventory, so the label and skin still fit
local function GetEmptyBottles(item, inventory)
	local bottles = {}

	for _, v in pairs(inventory:GetItems()) do
		if v.id != item.id and v.labelable and v.model == item.model and v:GetData("empty") then
			table.insert(bottles, v)
		end
	end

	return bottles
end

-- the label a bottle shows, as label data for an item of uniqueID
local function LabelFor(bottle, uniqueID)
	local label = bottle:GetData("label")

	if label == nil then
		label = bottle.uniqueID
	end

	return label != uniqueID and label or nil
end

ITEM.functions.TransferPills = {
	name = "medicalTransfer",
	tip = "medicalTransferTip",
	icon = "icon16/arrow_switch.png",
	isMulti = true,
	multiOptions = function(item, client)
		local options = {}

		for _, v in ipairs(GetEmptyBottles(item, client:GetCharacter():GetInventory())) do
			table.insert(options, {name = v:GetName(), data = {id = v.id}})
		end

		return options
	end,
	OnRun = function(item, data)
		local client = item.player
		local inventory = client:GetCharacter():GetInventory()
		local target = data and ix.item.instances[data.id]

		-- clicking the menu itself sends no bottle
		if !target or !table.HasValue(GetEmptyBottles(item, inventory), target) then return false end

		client:SetAction("@medicalTransferring", 3, function()
			-- either one could be gone by now
			if !ix.item.instances[item.id] or !ix.item.instances[target.id]
				or item.invID != inventory:GetID() or target.invID != inventory:GetID()
				or item:GetData("empty") or !target:GetData("empty") then
				return
			end

			ix.log.AddRaw(client:Name() .. " moved " .. item.uniqueID .. " (labeled " .. item:GetName() .. ") into " .. target:GetName())

			-- what's inside is the item type, so the full bottle gets remade as this medicine under the target's label
			if target.uniqueID == item.uniqueID then
				target:SetData("empty", nil)
			else
				local x, y, label = target.gridX, target.gridY, LabelFor(target, item.uniqueID)

				target:Remove()
				inventory:Add(item.uniqueID, 1, {label = label}, x, y)
			end

			item:SetData("empty", true)
		end)

		return false
	end,
	OnCanRun = function(item)
		local client = item.player

		return item.labelable and !IsValid(item.entity) and !item:GetData("empty")
			and IsValid(client) and #GetEmptyBottles(item, client:GetCharacter():GetInventory()) > 0
	end
}

if SERVER then
	util.AddNetworkString("ixHealingEffect")

	function SendHealingEffect(client)
		net.Start("ixHealingEffect")
		net.Send(client)
	end
else
	-- Green vignette healing effect
	local vignette = ix.util.GetMaterial("helix/gui/vignette.png")
	local vignetteAlpha = 0
	local vignetteMaxAlpha = 100
	local vignetteSpeed = 6
	local vignetteActive = false

	function RunHealingEffect()
		vignetteAlpha = 0 -- Start with zero opacity
		vignetteActive = true -- Activate the vignette effect

		-- Ramp up the effect to max alpha and then wind it down
		timer.Create("HealingEffectRampUp", 0.01, vignetteMaxAlpha / vignetteSpeed, function()
			vignetteAlpha = math.min(vignetteAlpha + vignetteSpeed, vignetteMaxAlpha)
		end)

		timer.Simple(1, function() -- After 1 second, start winding down the effect
			timer.Create("HealingEffectWindDown", 0.01, vignetteMaxAlpha / vignetteSpeed, function()
				vignetteAlpha = math.max(vignetteAlpha - vignetteSpeed, 0)
				if vignetteAlpha == 0 then
					vignetteActive = false -- Deactivate when fully transparent
				end
			end)
		end)
	end

	-- Hook to draw the vignette on the screen
	hook.Add("DrawOverlay", "DrawHealingVignette", function()
		if vignetteActive then
			surface.SetDrawColor(0, 240, 0, vignetteAlpha) -- Green color
			surface.SetMaterial(vignette)
			surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
		end
	end)

	net.Receive("ixHealingEffect", function()
		RunHealingEffect()
	end)
end

ITEM.functions.Apply = {
	OnRun = function(itemTable)
		local client = itemTable.player

		if itemTable:GetData("replikaOnly", itemTable.replikaOnly) then
			if not client:IsReplika() then
				client:NotifyLocalized("replikaUseOnly")
				client:SendErrorSound()
				return false
			end
		end

		-- the advanced healing system plugin can be turned off
		local medication_parentclass = KAHS_GetMedicament and ix.config.Get("AdvancedHealingSystemEnabled", true) and KAHS_GetMedicament(itemTable.uniqueID)

		if itemTable.onlyTreats and !(medication_parentclass and client:KAHS_CanUseHealingItem(medication_parentclass)) then
			client:NotifyLocalized("kahsNothingToTreat")
			client:SendErrorSound()
			return false
		end

		-- wounds can still be treated at high health
		local healthPercentage = client:Health() / client:GetMaxHealth()
		if healthPercentage >= 0.9 and !itemTable:HelpsSanity(client) and !(medication_parentclass and client:KAHS_CanUseHealingItem(medication_parentclass)) then
			client:NotifyLocalized("healthTooHigh")
			client:SendErrorSound()
			return false
		end

		local function apply()
			-- treat a health status too, if there's one this medicine works on
			if medication_parentclass and client:KAHS_CanUseHealingItem(medication_parentclass) then
				client:KAHS_UseHealingItem(client, itemTable.uniqueID, medication_parentclass)
			end

			local addHealth = itemTable:GetData("addHealth", itemTable.addHealth)
			local applySound = itemTable:GetData("applySound", itemTable.applySound)

			if applySound then
				client:EmitSound(applySound)
			end

			itemTable:RestoreSanity(client)
			SendHealingEffect(client)

			client:SetHealth(math.Clamp(client:Health() + addHealth, 0, client:GetMaxHealth()))
		end

		-- with the healing system it takes a moment, the item only gets used up once it's done
		if medication_parentclass then
			local inventoryID = itemTable.invID

			KAHS_StartTreatment(client, client, medication_parentclass, function()
				-- they could have dropped it while treating
				if !ix.item.instances[itemTable.id] or itemTable.invID != inventoryID then return end

				apply()
				itemTable:UseUp()
			end)

			return false
		end

		apply()
		itemTable:UseUp()

		return false
	end,
	-- nothing left in an empty bottle
	OnCanRun = function(item)
		return !item:GetData("empty") and !(ix.condition and ix.condition.IsBroken(item))
	end
}
