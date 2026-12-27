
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
    local glowsticks = {}
    local nextSearch = 0

    -- there can be a lot of items on the ground, so they're not all checked every frame
    local function FindGlowsticks()
        glowsticks = {}

        for _, entity in ipairs(ents.FindByClass("ix_item")) do
            local itemTable = entity:GetItemTable()

            if itemTable and itemTable.uniqueID == "glowstick" and entity:GetData("activated") then
                glowsticks[#glowsticks + 1] = entity
            end
        end
    end

    hook.Add("Think", "GlowstickLights", function()
        local time = CurTime()

        if nextSearch < RealTime() then
            nextSearch = RealTime() + 0.25
            FindGlowsticks()
        end

        if #glowsticks == 0 then return end

        local clientPos = LocalPlayer():GetPos()

        for _, entity in ipairs(glowsticks) do
            if !IsValid(entity) then continue end

            local pos = entity:GetPos()
            local size = 220 - clientPos:Distance(pos) / 9

            -- too far away to see it
            if size <= 0 then continue end

            local dlight = DynamicLight(entity:EntIndex())

            if dlight then
                -- keeps most of its light, then fades during the last few minutes
                local lifeTimePerc = math.Clamp((entity:GetData("stopIn", 0) - time) / glowstickLife, 0, 1)

                dlight.pos = pos
                dlight.r = 255
                dlight.g = 255
                dlight.b = 255
                dlight.brightness = 3
                dlight.decay = 1000
                dlight.size = size * math.min(0.3 + lifeTimePerc * 7, 1)
                dlight.dietime = time + 1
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
