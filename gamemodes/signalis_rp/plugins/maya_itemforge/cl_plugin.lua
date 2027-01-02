local PLUGIN = PLUGIN

net.Receive("ixItemForgeSync", function()
	local data = net.ReadData(net.ReadUInt(16))

	for uniqueID, definition in pairs(util.JSONToTable(util.Decompress(data))) do
		PLUGIN.items[uniqueID] = definition
		PLUGIN:RegisterItem(uniqueID, definition)
	end

	if (IsValid(PLUGIN.panel)) then
		PLUGIN.panel:PopulateList()
	end
end)

net.Receive("ixItemForgeRemove", function()
	local uniqueID = net.ReadString()

	PLUGIN:UnregisterItem(uniqueID)

	if (IsValid(PLUGIN.panel)) then
		PLUGIN.panel:OnItemRemoved(uniqueID)
	end
end)

net.Receive("ixItemForgeSaved", function()
	local uniqueID = net.ReadString()

	if (IsValid(PLUGIN.panel)) then
		PLUGIN.panel:SelectItem(uniqueID)
	end
end)

net.Receive("ixItemForgeOpen", function()
	if (IsValid(PLUGIN.panel)) then
		PLUGIN.panel:Remove()
	end

	PLUGIN.panel = vgui.Create("ixItemForge")
end)

function PLUGIN:SendItem(uniqueID, definition)
	local data = util.Compress(util.TableToJSON(definition))

	if (#data > self.maxNetSize) then
		ix.util.NotifyLocalized("forgeTooBig")
		return
	end

	net.Start("ixItemForgeSave")
		net.WriteString(uniqueID or "")
		net.WriteUInt(#data, 16)
		net.WriteData(data, #data)
	net.SendToServer()
end

function PLUGIN:SendAction(uniqueID, action, amount)
	net.Start("ixItemForgeAction")
		net.WriteString(uniqueID)
		net.WriteUInt(action, 2)
		net.WriteUInt(amount or 1, 8)
	net.SendToServer()
end
