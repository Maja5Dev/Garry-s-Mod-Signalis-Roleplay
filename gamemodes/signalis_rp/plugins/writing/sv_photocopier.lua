
local PLUGIN = PLUGIN

local function IsNearPhotocopier(client, copier)
	return IsValid(copier) and copier:GetClass() == "ix_writing_photocopier"
		and client:GetPos():DistToSqr(copier:GetPos()) <= PLUGIN.photocopierRange ^ 2
end

function PLUGIN:OpenPhotocopier(client, copier)
	if (IsNearPhotocopier(client, copier)) then
		netstream.Start(client, "ixWritingOpenPhotocopier", copier)
	end
end

-- firstPage and lastPage count only the written pages of the source, 0 copies all of them.
netstream.Hook("ixWritingPhotocopy", function(client, copier, sourceID, targetID, firstPage, lastPage)
	local character = client:GetCharacter()

	if (!character) then
		return
	end

	if (!IsNearPhotocopier(client, copier)) then
		client:NotifyLocalized("photocopierTooFar")
		return
	end

	local inventory = character:GetInventory()
	local source = inventory:GetItemByID(tonumber(sourceID) or 0)
	local target = inventory:GetItemByID(tonumber(targetID) or 0)

	if (!source or !target or source.base != "base_writing" or target.base != "base_writing") then
		return
	end

	if (source == target) then
		client:NotifyLocalized("photocopierSameDocument")
		return
	end

	if (!PLUGIN:CanEditDocument(client, target)) then
		client:NotifyLocalized("writingNotAllowed")
		return
	end

	PLUGIN:LoadPages(source, function(pages)
		-- Only the written pages are copied, in order, without the gaps between them.
		local written = {}

		for _, v in SortedPairs(pages) do
			if (PLUGIN:IsPageWritten(v)) then
				written[#written + 1] = v
			end
		end

		firstPage = math.floor(tonumber(firstPage) or 0)
		lastPage = math.floor(tonumber(lastPage) or 0)

		if (firstPage == 0 and lastPage == 0) then
			firstPage, lastPage = 1, #written
		end

		if (#written == 0 or firstPage < 1 or firstPage > lastPage or lastPage > #written) then
			client:NotifyLocalized("photocopierBadRange")
			return
		end

		local count = lastPage - firstPage + 1

		if (count > target.maxPages) then
			client:NotifyLocalized("photocopierNoRoom", target:GetName(), target.maxPages)
			return
		end

		local newPages = {}

		for i = firstPage, lastPage do
			newPages[#newPages + 1] = written[i]
		end

		target:SetPages(newPages, character:GetID())

		local title = source:GetData("title")

		if (title and target.canChangeTitle) then
			target:SetTitle(target, title)
		end

		client:NotifyLocalized("photocopierCopied", count, target:GetName())
	end)
end)

-- The machines this plugin saves, by the key they're saved under.
local machines = {
	photocopiers = "ix_writing_photocopier",
	examiners = "ix_writing_examiner"
}

function PLUGIN:SaveData()
	local data = {}

	for key, class in pairs(machines) do
		data[key] = {}

		for _, entity in ipairs(ents.FindByClass(class)) do
			table.insert(data[key], {
				pos = entity:GetPos(),
				angles = entity:GetAngles()
			})
		end
	end

	self:SetData(data)
end

function PLUGIN:LoadData()
	local data = self:GetData() or {}

	for key, class in pairs(machines) do
		for _, info in ipairs(data[key] or {}) do
			local entity = ents.Create(class)
			entity:SetPos(info.pos)
			entity:SetAngles(info.angles)
			entity:Spawn()
		end
	end
end
