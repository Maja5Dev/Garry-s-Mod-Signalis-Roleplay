
ITEM.name = "Heavy Assault Suit"
ITEM.description = "The armor plating of a KASR in navy blue and black, refitted for a Gestalt and worn with a closed helmet."
ITEM.category = "Clothing"
ITEM.model = "models/armor prop/gestalt/gmaa/gestalt_medium_assault_armor.mdl"
ITEM.outfitCategory = "body"

ITEM.replacement = "models/rotfront/psou_heavy_m.mdl"
ITEM.newSkin = 0

ITEM.weight = 14

ITEM.width = 3
ITEM.height = 4

if (CLIENT) then
	function ITEM:PopulateTooltip(tooltip)
		local panel = tooltip:AddRowAfter("name", "ammo")
		panel:SetBackgroundColor(Color(102, 0, 0))
		panel:SetText("Protects the whole body. Take off helmets and masks before putting it on.")
		panel:SizeToContents()
	end
end

-- every other outfit the character is wearing
function ITEM:GetOtherOutfits(character)
	local outfits = {}

	for _, item in pairs(character:GetInventory():GetItems()) do
		if (item.id != self.id and item.outfitCategory and item:GetData("equip")) then
			outfits[#outfits + 1] = item
		end
	end

	return outfits
end

-- It's a model of its own with a male body, and what's worn under it wouldn't come off right
function ITEM:CanEquipOutfit(client)
	local character = client:GetCharacter()

	if (character and string.find(character.vars.class or "", "gestalt", 1, true) and !client:IsFemale() and
		#self:GetOtherOutfits(character) == 0) then
		return true
	end

	client:NotifyLocalized("cannotEquipOutfit")
	return false
end

-- helmets and masks that were put on over the suit are still worn after it
function ITEM:OnUnequipped()
	local client = self.player
	local character = IsValid(client) and client:GetCharacter()
	if (!character) then return end

	local groups = character:GetData("groups", {})

	for _, item in ipairs(self:GetOtherOutfits(character)) do
		local bodyGroups = item:GetRotfrontGroups(client) or item.bodyGroups or {}

		if (isfunction(bodyGroups)) then
			bodyGroups = item:bodyGroups(client)
		end

		for name, value in pairs(bodyGroups) do
			local index = client:FindBodygroupByName(name)

			if (index > -1) then
				client:SetBodygroup(index, value)
				groups[index] = value
			end
		end
	end

	character:SetData("groups", groups)

	-- the suit remembers how it looked, but those belong to the items: 2 is Headgear and 3 is Mask
	local suitGroups = self:GetData("groups", {})

	if (#self:GetOtherOutfits(character) > 0) then
		suitGroups[2] = nil
		suitGroups[3] = nil
		self:SetData("groups", suitGroups)
	end
end
