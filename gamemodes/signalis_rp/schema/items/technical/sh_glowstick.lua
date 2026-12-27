
ITEM.name = "Glowstick"
ITEM.model = Model("models/eternalis/items/technical/glowstick.mdl")
ITEM.description = "A small, disposable light source that can be activated by bending the stick."
ITEM.skin = 0

ITEM.weight = 0.1

-- in seconds
local glowstickLife = 3600

function ITEM:GetDescription()
	if self:GetData("usedup") then
		return self.description .. "\nThis one has burned out."
	end

	return self.description
end

-- Inventory drawing
if (CLIENT) then
	function ITEM:PaintOver(item, w, h)
		if item:GetData("activated") then
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawRect(w - 14, h - 14, 8, 8)
		end
	end
end

ITEM.functions.Activate = {
	name = "Activate",
	tip = "activateTip",
	icon = "icon16/tick.png",
	OnRun = function(item)
		item:SetData("activated", true)
		item:SetData("stopIn", CurTime() + glowstickLife)
		return false
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity) and IsValid(item.player) and item:GetData("activated") != true and item:GetData("usedup", false) != true
	end
}

if CLIENT then
    hook.Add("Think", "GlowstickLights", function()
        for _, entity in ipairs(ents.FindByClass("ix_item")) do
            local itemTable = entity:GetItemTable()
            if itemTable and entity:GetData("activated") then
                if itemTable.uniqueID == "glowstick" then
                    local dist = LocalPlayer():GetPos():Distance(entity:GetPos())
                    local dlight = DynamicLight(entity:EntIndex())

                    -- keeps most of its light, then fades during the last few minutes
                    local lifeTimePerc = math.Clamp((entity:GetData("stopIn", 0) - CurTime()) / glowstickLife, 0, 1)
                    local size = math.max(220 - (dist / 9), 0) * math.min(0.3 + lifeTimePerc * 7, 1)

                    if dlight then
                        dlight.pos = entity:GetPos()
                        dlight.r = 255
                        dlight.g = 255
                        dlight.b = 255
                        dlight.brightness = 3
                        dlight.decay = 1000
                        dlight.size = size
                        dlight.dietime = CurTime() + 1
                    end
                end
            end
        end
    end)
else
    timer.Create("GlowstickChecks", 1, 0, function()
        for _, entity in ipairs(ents.FindByClass("ix_item")) do
            if entity.GetItemTable and entity:GetData("activated") then
                local itemTable = entity:GetItemTable()
                local timeLeft = entity:GetData("stopIn", 0) - CurTime()

                -- CurTime starts over with the map, so one from before a restart can have too much time left
                if itemTable.uniqueID == "glowstick" and (timeLeft < 0 or timeLeft > glowstickLife) then
                    -- the entity only has a copy of the data
                    local item = ix.item.instances[entity.ixItemID]

                    if item then
                        item:SetData("activated", false)
                        item:SetData("usedup", true)
                    end
                end
            end
        end
    end)
end
