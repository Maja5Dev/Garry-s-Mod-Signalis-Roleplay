
ITEM.name = "Radio receiver module"
ITEM.model = Model("models/eternalis/items/equipment/radio_module.mdl")
ITEM.description = "Radio receiver module that operates between 50 and 250 KHz. Powered by internal Replika power supply when installed."
ITEM.skin = 0

ITEM.weight = 0.3
ITEM.equipSlot = "module"

ITEM.isBag = true
ITEM.dontShowView = true
ITEM.AllowItemNesting = true

-- Inventory drawing
if (CLIENT) then
	function ITEM:PaintOver(item, w, h)
		if (item:GetData("equip")) then
			surface.SetDrawColor(110, 255, 110, 100)
			surface.DrawRect(w - 14, h - 14, 8, 8)
		end
	end
end

if CLIENT then
	net.Receive("ixUnequippedRadioModule", function()
		local index = net.ReadString()

		if index and IsValid(ix.gui.radioModule) then
			ix.gui.radioModule:Remove()
		end
	end)

	net.Receive("ixEquippedRadioModule", function()
		local index = net.ReadString()

		if index then
			CreateRadioPanel(index)
		end
	end)
else
	util.AddNetworkString("ixUnequippedRadioModule")
	util.AddNetworkString("ixEquippedRadioModule")

	util.AddNetworkString("ixRadioEnabled")
	util.AddNetworkString("ixRadioFrequency")

	net.Receive("ixRadioEnabled", function(len, client)
		local invID = net.ReadUInt(18)
		-- the same limits as the panel
		local frequency = math.Clamp(net.ReadUInt(18), 50000, 250000)
		local enabled = net.ReadBool()
	
		if isnumber(invID) and isbool(enabled) then
			local character = client:GetCharacter()
			if character then
				local inventory = character:GetInventory()
				if inventory then
					for k,v in pairs(inventory:GetItemsByUniqueID("module_radio", true)) do
						if v.invID == invID then
							v:SetData("enabled", enabled)
							v:SetData("frequency", frequency)
						end
					end
				end
			end
		end
	end)

	net.Receive("ixRadioFrequency", function(len, client)
		local invID = net.ReadUInt(18)
		-- the same limits as the panel
		local frequency = math.Clamp(net.ReadUInt(18), 50000, 250000)
	
		if isnumber(invID) and isnumber(frequency) then
			local character = client:GetCharacter()
			if character then
				local inventory = character:GetInventory()
				if inventory then
					for k,v in pairs(inventory:GetItemsByUniqueID("module_radio", true)) do
						if v.invID == invID then
							v:SetData("frequency", frequency)
						end
					end
				end
			end
		end
	end)
end

function ITEM:EquipRadioModule(client)
	self:SetData("equip", true)

	if (!IsValid(client)) then return end

	client:SendPlaySound("eternalis/items/equip.wav")

	net.Start("ixEquippedRadioModule")
		net.WriteString(self.invID)
	net.Send(client)
end

function ITEM:UnequipRadioModule(client)
	self:SetData("equip", false)

	-- nobody has it when it was in a container or on a corpse
	if (!IsValid(client)) then return end

	net.Start("ixUnequippedRadioModule")
		net.WriteString(self.invID)
	net.Send(client)
end

ITEM:Hook("drop", function(item)
	if (item:GetData("equip")) then
		local character = ix.char.loaded[item.owner]
		local client = character and character:GetPlayer() or item:GetOwner()

		item.player = client
        item:UnequipRadioModule(client)
	end
end)

-- The panel finds the module by its inventory, so it's opened again when an equipped one moves into its slot
function ITEM:OnTransferred(curInv, inventory)
	local client = self:GetData("equip") and inventory.GetOwner and inventory:GetOwner()

	if (IsValid(client)) then
		net.Start("ixUnequippedRadioModule")
			net.WriteString(curInv:GetID())
		net.Send(client)

		net.Start("ixEquippedRadioModule")
			net.WriteString(inventory:GetID())
		net.Send(client)
	end
end

ITEM.functions.EquipUn = {
	name = "Unequip",
	tip = "equipTip",
	icon = "icon16/cross.png",
	OnRun = function(item)
		local character = ix.char.loaded[item.owner]
		local client = character and character:GetPlayer() or item:GetOwner()

		client:SendPlaySound("eternalis/items/equip.wav")
        item:UnequipRadioModule(client)
		return false
	end,
	OnCanRun = function(item)
		local client = item.player

		return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") == true and
			hook.Run("CanPlayerUnequipItem", client, item) != false
	end
}

ITEM.functions.Equip = {
	name = "Equip",
	tip = "equipTip",
	icon = "icon16/tick.png",
	OnRun = function(item)
		local client = item.player
		local char = client:GetCharacter()
		local items = char:GetInventory():GetItems()

		for _, v in pairs(items) do
			if (v.uniqueID and v.uniqueID == "module_radio" and v.id != item.id and v.data.equip) then
                return false
			end
		end

		item:EquipRadioModule(client)
		return false
	end,
	OnCanRun = function(item)
		local client = item.player

		--if !client:IsReplika() then return false end -- TODO: Make a radio for gestalts

		return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") != true and
			hook.Run("CanPlayerEquipItem", client, item) != false
	end
}

function ITEM:CanTransfer(oldInventory, newInventory)
	if (newInventory and self:GetData("equip")) then
		return false
	end

	return true
end

function ITEM:OnRemoved()
	if (self.invID != 0 and self:GetData("equip")) then
		self.player = self:GetOwner()
        self:UnequipRadioModule(self.player)
		self.player = nil
	end
end





----------------------------------------- PANEL -----------------------------------------

function CreateRadioPanel(index)
	-- it's a string when it comes from the server
	index = tonumber(index)

	-- not ix.gui["inv"..index], Helix would try to put the items of that inventory into it
	local panel = ix.gui.radioModule
	if (IsValid(panel)) then
		panel:Remove()
	end

	local parent = ix.gui.menuInventoryContainer
	if IsValid(parent) then
		panel = vgui.Create("ixRadioPanel", parent)
		panel:SetParent(parent)
		panel:ShowCloseButton(true)
		panel:MoveToFront()
		panel.index = index

		ix.gui.radioModule = panel
	end
end

-- Not an option in the item menu, the inventory calls it to open the panel of an equipped module
ITEM.functions.View = {
	OnClick = function(item)
		if item:GetData("equip") then
			CreateRadioPanel(item.invID)
		end

		return false
	end,
	OnCanRun = function(item)
		return false
	end
}
