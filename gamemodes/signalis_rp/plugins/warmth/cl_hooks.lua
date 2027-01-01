
local PLUGIN = PLUGIN

function PLUGIN:GetWarmthText(amount)
	if (amount > 75) then
		return L("warmthWarm")
	elseif (amount > 50) then
		return L("warmthChilly")
	elseif (amount > 25) then
		return L("warmthCold")
	else
		return L("warmthFreezing")
	end
end

local outsideText
local nextCheck = 0

-- The temperature while they're outside, nil indoors. This runs every frame, so it's only checked once a second
function PLUGIN:GetOutsideText()
	if (nextCheck < RealTime()) then
		nextCheck = RealTime() + 1
		outsideText = !self:PlayerIsInside(LocalPlayer())
			and L("warmthTemperature", math.Round(self:GetTemperature())) or nil
	end

	return outsideText
end

function PLUGIN:WarmthEnabled()
	ix.bar.Add(function()
		local character = LocalPlayer():GetCharacter()

		if (character) then
			local warmth = character:GetWarmth()
			return warmth / 100, self:GetOutsideText() or self:GetWarmthText(warmth)
		end

		return false
	end, Color(200, 50, 40), nil, "warmth")
end

function PLUGIN:WarmthDisabled()
	ix.bar.Remove("warmth")
end
