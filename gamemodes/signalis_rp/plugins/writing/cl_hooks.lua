
local PLUGIN = PLUGIN

netstream.Hook("ixViewPaper", function(maxPages, startFromPage0, backgroundPhoto, itemID, pages, bEditable)
	bEditable = tobool(bEditable)

	if bEditable then
		local panel = vgui.Create("ixPaperEdit")
		panel.maxPages = math.max(maxPages, table.maxn(pages)) -- pre-written books can have more pages than maxPages
		panel.startFromPage0 = startFromPage0
		panel:SetPages(pages)
		panel:SetEditable(bEditable)
		panel:SetItemID(itemID)
	else
		local panel = vgui.Create("ixPaperView")
		panel.pages = pages
		panel.maxPages = maxPages
		panel.startFromPage0 = startFromPage0
		if backgroundPhoto then
			panel.img_bg:SetImage(backgroundPhoto)
		end
		panel:SetItemID(itemID)
	end
end)

netstream.Hook("ixEditTitlePaper", function(itemID)
	local panel = vgui.Create("ixPaperEditTitle")
	panel:SetItemID(itemID)
end)


netstream.Hook("ixGenericItemEdit", function(itemID, dataType, maxLength)
	local panel = vgui.Create("ixGenericEdit")
	panel.itemID = itemID
	panel.dataType = dataType
	panel.maxLength = maxLength
	panel:AfterInit()
end)

netstream.Hook("ixWritingOpenPhotocopier", function(copier)
	if (IsValid(copier)) then
		vgui.Create("ixPhotocopier"):SetCopier(copier)
	end
end)
