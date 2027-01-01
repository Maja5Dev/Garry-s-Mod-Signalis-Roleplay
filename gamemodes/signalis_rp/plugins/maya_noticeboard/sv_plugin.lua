local PLUGIN = PLUGIN

util.AddNetworkString("ixNoticeboardOpen")
util.AddNetworkString("ixNoticeboardAction")

local PIN_SOUND = "physics/cardboard/cardboard_box_impact_soft2.wav"
local TAKE_SOUND = "eternalis/signalis_ui/page_turn.wav"

ix.log.AddType("noticeboard", function(client, action, name, id)
	return string.format("%s %s \"%s\" (#%s) on a noticeboard.", client:Name(), action, name, id)
end)

local function CanUse(client, board)
	if (!IsValid(board) or board:GetClass() != "ix_noticeboard" or !client:GetCharacter() or !client:Alive()
		or client:IsRestricted() or !board:GetInventory()) then
		return false
	end

	if (client:EyePos():DistToSqr(board:NearestPoint(client:EyePos())) > PLUGIN.useDistance ^ 2) then
		client:NotifyLocalized("noticeboardTooFar")
		return false
	end

	return true
end

local function CanTake(client, item)
	return client:IsStaff() or ix.config.Get("noticeboardAnyoneTakes", false)
		or item:GetData("pinnedBy") == client:GetCharacter():GetID()
end

-- The oldest ones first
function PLUGIN:GetNotices(board)
	local items = {}

	for _, item in pairs(board:GetInventory():GetItems()) do
		items[#items + 1] = item
	end

	table.sort(items, function(a, b)
		local timeA, timeB = a:GetData("pinnedTime", 0), b:GetData("pinnedTime", 0)

		if (timeA == timeB) then
			return a:GetID() < b:GetID()
		end

		return timeA < timeB
	end)

	return items
end

function PLUGIN:OpenBoard(client, board)
	if (!CanUse(client, board)) then return end

	local items = self:GetNotices(board)

	net.Start("ixNoticeboardOpen")
		net.WriteEntity(board)
		net.WriteUInt(#items, 8)

		for _, item in ipairs(items) do
			net.WriteUInt(item:GetID(), 32)
			net.WriteString(item:GetName())
			net.WriteBool(CanTake(client, item))
		end
	net.Send(client)
end

function PLUGIN:PinDocument(client, board, item)
	-- it has to be in the inventory of whoever pins it
	if (!item or item.base != "base_writing") then return end

	if (ix.plugin.Get("writing"):GetWrittenPages(item) == 0) then
		client:NotifyLocalized("noticeboardBlank")
		return
	end

	local bSuccess, phrase = item:Transfer(board:GetInventory():GetID(), nil, nil, client)

	if (!bSuccess) then
		client:NotifyLocalized(phrase == "noFit" and "noticeboardFull" or phrase or "notAllowed")
		return
	end

	item:SetData("pinnedBy", client:GetCharacter():GetID())
	item:SetData("pinnedTime", os.time())

	board:UpdateNotices()
	board:EmitSound(PIN_SOUND, 60)
	ix.log.Add(client, "noticeboard", "pinned", item:GetName(), item:GetID())
end

function PLUGIN:TakeDocument(client, board, item)
	if (!CanTake(client, item)) then
		client:NotifyLocalized("noticeboardNotYours")
		return
	end

	local bSuccess, phrase = item:Transfer(client:GetCharacter():GetInventory():GetID(), nil, nil, client)

	if (!bSuccess) then
		client:NotifyLocalized(phrase or "noFit")
		return
	end

	item:SetData("pinnedBy", nil)
	item:SetData("pinnedTime", nil)

	board:UpdateNotices()
	board:EmitSound(TAKE_SOUND, 60)
	ix.log.Add(client, "noticeboard", "took down", item:GetName(), item:GetID())
end

net.Receive("ixNoticeboardAction", function(_, client)
	local board = net.ReadEntity()
	local action = net.ReadUInt(2)
	local id = net.ReadUInt(32)

	if ((client.ixNextNoticeboard or 0) > CurTime()) then return end
	client.ixNextNoticeboard = CurTime() + 0.3

	if (!CanUse(client, board)) then return end

	if (action == PLUGIN.ACTION_PIN) then
		PLUGIN:PinDocument(client, board, client:GetCharacter():GetInventory():GetItemByID(id))
		PLUGIN:OpenBoard(client, board)

		return
	end

	local item = board:GetInventory():GetItemByID(id)

	-- someone else could have taken it down already
	if (!item) then
		PLUGIN:OpenBoard(client, board)
		return
	end

	if (action == PLUGIN.ACTION_READ) then
		ix.plugin.Get("writing"):OpenDocument(client, item, false)
	elseif (action == PLUGIN.ACTION_TAKE) then
		PLUGIN:TakeDocument(client, board, item)
		PLUGIN:OpenBoard(client, board)
	end
end)

function PLUGIN:CreateInventory(board)
	ix.inventory.New(0, "noticeboard", function(inventory)
		if (!IsValid(board)) then return end

		self:SetupInventory(board, inventory)
		self:SaveBoards()
	end)
end

function PLUGIN:SetupInventory(board, inventory)
	-- same as the containers plugin, so bags can't be put inside
	inventory.vars.isBag = true
	inventory.vars.isContainer = true

	board.inventoryID = inventory:GetID()
	board:UpdateNotices()
end

function PLUGIN:SaveBoards()
	-- Before the saved ones are loaded, or once the map is shutting down, this could overwrite them with nothing
	if (!self.bLoaded or ix.shuttingDown) then return end

	local data = {}

	for _, board in ipairs(ents.FindByClass("ix_noticeboard")) do
		if (board.inventoryID and !board.bRemoving) then
			data[#data + 1] = {
				pos = board:GetPos(),
				angles = board:GetAngles(),
				inventoryID = board.inventoryID
			}
		end
	end

	self:SetData(data)
end

function PLUGIN:SaveData()
	self:SaveBoards()
end

-- Cleaning up the map removes every board and then loads them again, so their documents have to stay in the database
function PLUGIN:PreCleanupMap()
	self:SaveBoards()

	for _, board in ipairs(ents.FindByClass("ix_noticeboard")) do
		board.bKeepInventory = true
	end
end

function PLUGIN:LoadData()
	for _, info in ipairs(self:GetData({})) do
		local board = ents.Create("ix_noticeboard")

		if (!IsValid(board)) then continue end

		board.inventoryID = info.inventoryID
		board:SetPos(info.pos)
		board:SetAngles(info.angles)
		board:Spawn()

		ix.inventory.Restore(info.inventoryID, self.columns, self.rows, function(inventory)
			if (IsValid(board)) then
				self:SetupInventory(board, inventory)
			end
		end)
	end

	self.bLoaded = true
end
