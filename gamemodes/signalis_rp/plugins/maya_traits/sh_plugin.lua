local PLUGIN = PLUGIN

PLUGIN.name = "Traits"
PLUGIN.author = "Maya"
PLUGIN.description = "Positive and negative traits picked at character creation, the negative ones pay for the positive ones."
PLUGIN.license = [[meow]]

ix.util.Include("sh_traits.lua")

ix.lang.AddTable("english", {
	-- the traits are the only thing on this page, every class has its attributes set by itself
	chooseSkills = "Choose your Traits",
	traits = "Traits",
	traitsPositive = "Positive",
	traitsNegative = "Negative",
	traitsPoints = "Points left: %d",
	traitsKindGestalt = "Gestalt",
	traitsKindReplika = "Replika",
	traitsKindBioresonant = "Bioresonant",
	traitsHint = "Negative traits give you points to spend on positive ones. You can also pick none.",
	traitsConflict = "You can't have both %s and %s.",
	traitsNotEnoughPoints = "You need %d more points for these traits, take a negative one or remove a positive one.",
	traitsTooMany = "You can't have more than %d traits.",

	traitsReasonEpisode = "It comes over you again",
	traitsReasonTelepathy = "Reaching out with your mind hurts",

	cmdCharAddTrait = "Give a character any trait, points and who it's meant for don't matter.",
	cmdCharRemoveTrait = "Take a trait away from a character.",
	cmdCharTraits = "List the traits of a character.",
	cmdCharEditTraits = "Open a menu to change the traits of a character.",
	traitsEditTitle = "Traits of %s",
	traitsEditHint = "Points and who a trait is meant for don't matter here.",
	traitsSaved = "You have changed the traits of %s.",
	traitNotFound = "There is no trait called '%s'.",
	traitAlreadyHas = "%s already has the trait %s.",
	traitDoesntHave = "%s doesn't have the trait %s.",
	traitAdded = "%s now has the trait %s.",
	traitRemoved = "%s no longer has the trait %s.",
	traitList = "%s has these traits: %s.",
	traitListNone = "%s has no traits."
})

local function refreshPlayers()
	if CLIENT then return end

	for _, v in ipairs(player.GetAll()) do
		PLUGIN:ApplyTraits(v)
	end
end

ix.config.Add("traitsEnabled", true, "Whether characters have traits, turning it off also stops the effects of picked ones", refreshPlayers, {
	category = "Traits"
})
ix.config.Add("traitsStartingPoints", 0, "Points everyone can spend on traits before taking any negative ones", nil, {
	data = {min = 0, max = 20},
	category = "Traits"
})
ix.config.Add("traitsMax", 8, "How many traits a new character can have, 0 means no limit", nil, {
	data = {min = 0, max = 30},
	category = "Traits"
})

function PLUGIN:AreTraitsEnabled()
	return ix.config.Get("traitsEnabled", true)
end

-- whether two traits can't be on the same character
function PLUGIN:DoTraitsConflict(first, second)
	local firstExcludes, secondExcludes = SH_TRAITS[first].excludes, SH_TRAITS[second].excludes

	return (firstExcludes and table.HasValue(firstExcludes, second))
		or (secondExcludes and table.HasValue(secondExcludes, first))
		or false
end

-- by class instead of faction, the Empire has both
function PLUGIN:GetClassKind(class)
	return class.uniqueID:find("replika", 1, true) and "replika" or "gestalt"
end

-- class is the class table, not its index
function PLUGIN:CanTakeTrait(traitID, class)
	local trait = SH_TRAITS[traitID]

	if !trait then return false end
	if trait.needs_config and !ix.config.Get(trait.needs_config, true) then return false end
	if trait.kind and class and trait.kind != self:GetClassKind(class) then return false end
	if trait.bioresonant and class and !class.isBioresonant then return false end
	if trait.canTake and class and trait.canTake(class) == false then return false end

	return true
end

function PLUGIN:GetTraitPoints(traits)
	local points = ix.config.Get("traitsStartingPoints", 0)

	for _, traitID in ipairs(traits) do
		points = points - SH_TRAITS[traitID].cost
	end

	return points
end

-- returns a clean list, or false and why it's not allowed. The server runs this on whatever the client sent.
function PLUGIN:ValidateTraits(traits, class)
	if !self:AreTraitsEnabled() or traits == nil then return {} end
	if !istable(traits) then return false, "unknownError" end

	local result, picked = {}, {}

	for _, traitID in ipairs(traits) do
		if !isstring(traitID) or picked[traitID] or !self:CanTakeTrait(traitID, class) then
			return false, "unknownError"
		end

		for _, other in ipairs(result) do
			if self:DoTraitsConflict(traitID, other) then
				return false, "traitsConflict", SH_TRAITS[other].name, SH_TRAITS[traitID].name
			end
		end

		picked[traitID] = true
		result[#result + 1] = traitID
	end

	local max = ix.config.Get("traitsMax", 8)
	if max > 0 and #result > max then
		return false, "traitsTooMany", max
	end

	local points = self:GetTraitPoints(result)
	if points < 0 then
		return false, "traitsNotEnoughPoints", -points
	end

	return result
end

-- by ID or name, for the commands
function PLUGIN:FindTrait(text)
	text = string.Trim(text):lower()

	for traitID, trait in pairs(SH_TRAITS) do
		if traitID == text or trait.name:lower() == text then
			return traitID, trait
		end
	end
end

-- The list is kept in the character's data, so there's no extra database column and only the owner gets it.
ix.char.RegisterVar("traits", {
	default = {},
	isLocal = true,
	category = "attributes",
	OnSet = function(character, value)
		character:SetData("traits", #value > 0 and value or nil)

		local client = character:GetPlayer()

		if IsValid(client) and client:GetCharacter() == character then
			PLUGIN:ApplyTraits(client)
		end
	end,
	OnGet = function(character)
		return character:GetData("traits", {})
	end,
	ShouldDisplay = function(self, container, payload)
		return PLUGIN:AreTraitsEnabled() and ix.class.list[payload.class] != nil
	end,
	OnDisplay = function(self, container, payload)
		payload.traits = {}

		-- the fork only makes progress bar segments for the pages before this one, and resets them after this runs
		timer.Simple(0, function()
			if !IsValid(container) then return end

			local menu = container:GetParent():GetParent()

			if IsValid(menu) and IsValid(menu.progress) and !table.HasValue(menu.progress:GetSegments(), L("traits")) then
				menu.progress:AddSegment("@traits")
			end
		end)

		local panel = container:Add("ixTraitPicker")
		panel:Dock(TOP)
		panel:SetTall(ScrH() * 0.5)
		panel:Setup(ix.class.list[payload.class], payload)

		return panel
	end,
	OnValidate = function(self, value, payload)
		return PLUGIN:ValidateTraits(value, ix.class.list[payload.class])
	end,
	OnAdjust = function(self, client, payload, value, newPayload)
		-- not value, that's what the client sent
		local traits = payload.traits
		payload.traits = nil

		if #traits > 0 then
			newPayload.data = newPayload.data or {}
			newPayload.data.traits = traits
		end
	end
})

local charMeta = ix.meta.character
local plymeta = FindMetaTable("Player")

function charMeta:HasTrait(traitID)
	return PLUGIN:AreTraitsEnabled() and table.HasValue(self:GetTraits(), traitID)
end

-- These work on the server and for your own character on the client, other clients don't know your traits.
function charMeta:GetTraitMultiplier(name)
	local result = 1

	if !PLUGIN:AreTraitsEnabled() then return result end

	for _, traitID in ipairs(self:GetTraits()) do
		local trait = SH_TRAITS[traitID]

		-- it could have been removed from the list since
		if trait and trait.multipliers then
			result = result * (trait.multipliers[name] or 1)
		end
	end

	return result
end

function charMeta:GetTraitBonus(name)
	local result = 0

	if !PLUGIN:AreTraitsEnabled() then return result end

	for _, traitID in ipairs(self:GetTraits()) do
		local trait = SH_TRAITS[traitID]

		if trait and trait.bonuses then
			result = result + (trait.bonuses[name] or 0)
		end
	end

	return result
end

-- the value of a field like cough or hears_telepathy, and the ID of the trait it's from
function charMeta:GetTraitField(name)
	if !PLUGIN:AreTraitsEnabled() then return end

	for _, traitID in ipairs(self:GetTraits()) do
		local trait = SH_TRAITS[traitID]

		if trait and trait[name] then
			return trait[name], traitID
		end
	end
end

function plymeta:GetTraitField(name)
	local character = self:GetCharacter()

	if character then
		return character:GetTraitField(name)
	end
end

function plymeta:GetTraitMultiplier(name)
	local character = self:GetCharacter()

	return character and character:GetTraitMultiplier(name) or 1
end

-- same way the healing system slows people down, so class speed and stamina don't overwrite it
function PLUGIN:SetupMove(client, mv)
	if client:GetMoveType() == MOVETYPE_NOCLIP then return end

	local mul = client:GetTraitMultiplier("speed")

	if mul != 1 then
		mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * mul)
		mv:SetMaxSpeed(mv:GetMaxSpeed() * mul)
	end
end

function PLUGIN:GetPlayerPunchDamage(client, damage, context)
	context.damage = context.damage * client:GetTraitMultiplier("punch")
end

ix.command.Add("CharAddTrait", {
	description = "@cmdCharAddTrait",
	adminOnly = true,
	arguments = {ix.type.character, ix.type.text},
	OnRun = function(self, client, target, text)
		local traitID, trait = PLUGIN:FindTrait(text)

		if !traitID then
			return "@traitNotFound", text
		end

		local traits = table.Copy(target:GetTraits())

		if table.HasValue(traits, traitID) then
			return "@traitAlreadyHas", target:GetName(), trait.name
		end

		for _, other in ipairs(traits) do
			if SH_TRAITS[other] and PLUGIN:DoTraitsConflict(traitID, other) then
				return "@traitsConflict", SH_TRAITS[other].name, trait.name
			end
		end

		traits[#traits + 1] = traitID
		target:SetTraits(traits)

		return "@traitAdded", target:GetName(), trait.name
	end
})

ix.command.Add("CharRemoveTrait", {
	description = "@cmdCharRemoveTrait",
	adminOnly = true,
	arguments = {ix.type.character, ix.type.text},
	OnRun = function(self, client, target, text)
		local traitID, trait = PLUGIN:FindTrait(text)

		if !traitID then
			return "@traitNotFound", text
		end

		local traits = table.Copy(target:GetTraits())

		if !table.RemoveByValue(traits, traitID) then
			return "@traitDoesntHave", target:GetName(), trait.name
		end

		target:SetTraits(traits)

		return "@traitRemoved", target:GetName(), trait.name
	end
})

ix.command.Add("CharTraits", {
	description = "@cmdCharTraits",
	adminOnly = true,
	arguments = ix.type.character,
	OnRun = function(self, client, target)
		local names = {}

		for _, traitID in ipairs(target:GetTraits()) do
			names[#names + 1] = SH_TRAITS[traitID] and SH_TRAITS[traitID].name or traitID
		end

		if #names == 0 then
			return "@traitListNone", target:GetName()
		end

		return "@traitList", target:GetName(), table.concat(names, ", ")
	end
})

ix.command.Add("CharEditTraits", {
	description = "@cmdCharEditTraits",
	adminOnly = true,
	arguments = ix.type.character,
	OnRun = function(self, client, target)
		PLUGIN:OpenTraitEditor(client, target)
	end
})

-- the same menu from the context menu of a player
properties.Add("admin_traits", {
	MenuLabel = "Edit Traits",
	Order = 425,
	MenuIcon = "icon16/user_comment.png",

	Filter = function(self, entity, client)
		return IsValid(entity) and entity:IsPlayer() and entity:GetCharacter() != nil and client:IsStaff()
			and gamemode.Call("CanProperty", client, self.InternalName, entity) != false
	end,

	Action = function(self, entity)
		self:MsgStart()
			net.WriteEntity(entity)
		self:MsgEnd()
	end,

	Receive = function(self, length, client)
		local entity = net.ReadEntity()
		if !self:Filter(entity, client) then return end

		PLUGIN:OpenTraitEditor(client, entity:GetCharacter())
	end
})

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
