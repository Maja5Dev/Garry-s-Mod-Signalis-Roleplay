ITEM.name = "Award Base"
ITEM.model = Model("models/signalis_rp/medal.mdl")
ITEM.description = "Something to be proud of."
ITEM.category = "Awards"
ITEM.skin = 0
ITEM.width = 1
ITEM.height = 1
ITEM.weight = 0.05

-- All awards share two models, and icons are only remembered by their model
ITEM.forceRender = true
ITEM.iconCam = {
	pos = Vector(100, 0, 0.75),
	ang = Angle(0, 180, 0),
	fov = 4
}

function ITEM:GetDescription()
	local name, reason = self:GetData("awardedTo"), self:GetData("reason")
	if (!name) then
		return self.description
	end

	local phrase = reason and "awardGivenToReason" or "awardGivenTo"

	return self.description .. "\n" .. (CLIENT and L(phrase, name, reason) or "")
end

if (CLIENT) then
	function ITEM:PaintOver(item, w, h)
		if (item:GetData("pinned")) then
			surface.SetDrawColor(110, 255, 110, 100)
			surface.DrawRect(w - 14, h - 14, 8, 8)
		end
	end
end

-- The logic is in the awards plugin, only what someone carries themselves can be worn
local function IsCarried(item)
	return !IsValid(item.entity) and IsValid(item.player)
end

ITEM.functions.Pin = {
	name = "awardPin",
	icon = "icon16/medal_gold_add.png",
	OnRun = function(item)
		ix.plugin.Get("maya_awards"):PinAward(item.player, item)

		return false
	end,
	OnCanRun = function(item)
		return IsCarried(item) and !item:GetData("pinned")
	end
}

ITEM.functions.Unpin = {
	name = "awardUnpin",
	icon = "icon16/medal_gold_delete.png",
	OnRun = function(item)
		ix.plugin.Get("maya_awards"):UnpinAward(item.player, item)

		return false
	end,
	OnCanRun = function(item)
		return IsCarried(item) and item:GetData("pinned") == true
	end
}
