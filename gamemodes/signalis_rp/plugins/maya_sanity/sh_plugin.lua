local PLUGIN = PLUGIN

PLUGIN.name = "Sanity"
PLUGIN.author = "Maya"
PLUGIN.description = "Characters have a sanity from 0 to 100, losing it makes them see and hear things. Ported from Breach 2, with persona degradation and bioresonance from Signalis."
PLUGIN.license = [[meow]]

PLUGIN.MAX_SANITY = 100

-- the highest sanity that still counts as each level, the same ones as in Breach 2
-- 1 insane, 2 on the verge of breaking, 3 very anxious, 4 stressed, 5 sane, 6 fully sane
PLUGIN.levels = {15, 30, 50, 75, 95, 100}

-- how unstable fists are, the first one with sanity below "below" is used
-- damage: multiplier of the punch, cost: sanity lost by punching someone, heal: health gained by punching someone
PLUGIN.fists = {
	{below = 10, damage = 2.5, cost = 100, heal = 6},
	{below = 35, damage = 1.75, cost = 5, heal = 4},
	{below = 65, damage = 1.5, cost = 3, heal = 2},
	{below = math.huge, damage = 1, cost = 1, heal = 0}
}

local function resyncEveryone()
	if CLIENT then return end

	for _, client in ipairs(player.GetAll()) do
		client:SyncSanity()
	end
end

ix.config.Add("sanitySystemEnabled", true, "Enable the sanity system", resyncEveryone, {
	category = "Sanity"
})
ix.config.Add("sanityInterval", 30, "Seconds between each passive sanity change", nil, {
	data = {min = 1, max = 600},
	category = "Sanity"
})
ix.config.Add("sanityBaseChange", 0.5, "Sanity gained every interval, negative makes everyone slowly lose it. The sanity property of areas (/AreaEdit) is added to this", nil, {
	data = {min = -10, max = 10, decimals = 1},
	category = "Sanity"
})
ix.config.Add("sanityChangeMultiplier", 1, "Multiplier of all sanity changes", nil, {
	data = {min = 0, max = 10, decimals = 1},
	category = "Sanity"
})
ix.config.Add("sanityDamage", true, "Whether getting hurt and hurting people lowers sanity", nil, {
	category = "Sanity"
})
ix.config.Add("sanityDamageLoss", 0.1, "Sanity lost for each point of damage taken, hurting people costs three quarters of it", nil, {
	data = {min = 0, max = 1, decimals = 2},
	category = "Sanity"
})
ix.config.Add("sanityFists", true, "Whether low sanity makes fists stronger, and punching people costs sanity but gives some health back", nil, {
	category = "Sanity"
})
ix.config.Add("sanityForcedAttack", false, "Whether insane people can lose control and attack someone near them, only while their weapon is raised", nil, {
	category = "Sanity"
})

ix.config.Add("sanityHallucinations", true, "Whether low sanity makes people see things at the edge of their view, mostly in the dark", nil, {
	category = "Sanity"
})
ix.config.Add("sanityCorrupted", true, "Whether the insane see other people as corrupted Replikas. Only they see it, nobody's real model changes", nil, {
	category = "Sanity"
})
ix.config.Add("sanityDread", true, "Whether being alone in the dark for minutes makes even sane people see something once in a while", nil, {
	category = "Sanity"
})
ix.config.Add("sanityWhispers", true, "Whether the insane read whispers in their chat that nobody said. They never use the name of another character", nil, {
	category = "Sanity"
})
ix.config.Add("sanityFalseSpeech", true, "Whether the insane sometimes read a whisper from someone nearby who never said it. Only they see it, it's not in the logs", nil, {
	category = "Sanity"
})
ix.config.Add("sanityTransmissions", true, "Whether the insane sometimes hear number stations reading random numbers over each other through static", nil, {
	category = "Sanity"
})
ix.config.Add("sanityWitness", 8, "Sanity lost by seeing someone die", nil, {
	data = {min = 0, max = 100},
	category = "Sanity"
})
ix.config.Add("sanitySleep", 3, "Sanity gained every interval while sleeping", nil, {
	data = {min = 0, max = 50, decimals = 1},
	category = "Sanity"
})

ix.config.Add("sanityFaint", true, "Whether people who stay insane for too long faint", nil, {
	category = "Sanity"
})
ix.config.Add("sanityFaintTime", 5, "Minutes someone can be insane (15 sanity or less) before they faint, the hallucinations build up over the same time. Getting better or lying down makes it go back", nil, {
	data = {min = 0.5, max = 60, decimals = 1},
	category = "Sanity"
})
ix.config.Add("sanityFaintLength", 30, "Seconds someone stays down after fainting", nil, {
	data = {min = 10, max = 300},
	category = "Sanity"
})

ix.config.Add("sanityFaintRecovery", 50, "How much sanity someone gets back from fainting", nil, {
	data = {min = 0, max = 100},
	category = "Sanity"
})

ix.config.Add("sanityJumpscare", 10, "The highest sanity at which something can run at people and tackle them. Above it they still faint, but without the jumpscare", nil, {
	data = {min = 0, max = 15},
	category = "Sanity"
})

ix.option.Add("sanityScreenEffects", ix.type.bool, true, {
	category = "Visual Effects"
})

-- set in /AreaEdit, they only do something while inside of the area
-- sanity: added to the change every interval
-- resonance: percent of bioresonant sickness per minute
-- memories: how often Replikas see Gestalt memories there, 1 is about every few minutes
function PLUGIN:SetupAreaProperties()
	ix.area.AddProperty("sanity", ix.type.number, 0)
	ix.area.AddProperty("resonance", ix.type.number, 0)
	ix.area.AddProperty("memories", ix.type.number, 0)
end

local plymeta = FindMetaTable("Player")

-- nil when this character's sanity isn't tracked, clients only know their own
function plymeta:GetSanity()
	return self:GetLocalVar("sanity")
end

function plymeta:GetSanityLevel()
	local sanity = self:GetSanity() or PLUGIN.MAX_SANITY

	for level, highest in ipairs(PLUGIN.levels) do
		if sanity <= highest then
			return level
		end
	end

	return #PLUGIN.levels
end

-- only for the ones who are really far gone, being insane isn't enough
function plymeta:CanBeJumpscared()
	return (self:GetSanity() or PLUGIN.MAX_SANITY) <= ix.config.Get("sanityJumpscare", 10)
end

-- multiplies like the healing system does, so both work at once
function PLUGIN:SetupMove(client, mv)
	local sanity = client:GetSanity()
	if !sanity or sanity >= 20 or client:GetMoveType() == MOVETYPE_NOCLIP then return end

	mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * 1.05)
	mv:SetMaxSpeed(mv:GetMaxSpeed() * 1.05)
end

ix.util.Include("sh_persona.lua")
ix.util.Include("sh_inspection.lua")

ix.util.Include("sv_plugin.lua")
ix.util.Include("sv_persona.lua")
ix.util.Include("sv_calibration.lua")
ix.util.Include("sv_inspection.lua")

ix.util.Include("cl_plugin.lua")
ix.util.Include("cl_memories.lua")
ix.util.Include("cl_hallucinations.lua")
ix.util.Include("cl_inspection.lua")
ix.util.Include("cl_buildup.lua")
ix.util.Include("cl_peripheral.lua")
ix.util.Include("cl_corrupted.lua")
ix.util.Include("cl_transmission.lua")
ix.util.Include("cl_camera.lua")

ix.command.Add("Sanity", {
	description = "@cmdSanity",
	OnRun = function(self, client)
		if !client:GetSanity() then
			return "@sanityNotTracked"
		end

		local level = client:GetSanityLevel()

		-- the insane can't always tell
		if level == 1 and math.random(1, 4) == 2 then
			return "@sanityLie" .. math.random(1, 5)
		end

		return "@sanityLevel" .. level
	end
})

ix.command.Add("CharSetSanity", {
	description = "@cmdCharSetSanity",
	adminOnly = true,
	arguments = {ix.type.character, ix.type.number},
	OnRun = function(self, client, character, amount)
		local target = character:GetPlayer()

		if !IsValid(target) then
			return "@plyNoExist"
		end

		if !target:IsSanityEnabled() then
			return "@sanityNotTrackedFor", character:GetName()
		end

		target:SetSanity(amount)

		return "@sanitySet", character:GetName(), target:GetSanity()
	end
})

-- strength: 0 to 1, how bad it is. More voices, and from 0.65 on it gets louder until it suddenly cuts off
ix.command.Add("CharTransmission", {
	description = "@cmdCharTransmission",
	adminOnly = true,
	arguments = {ix.type.character, bit.bor(ix.type.number, ix.type.optional)},
	OnRun = function(self, client, character, strength)
		local target = character:GetPlayer()

		if !IsValid(target) then
			return "@plyNoExist"
		end

		net.Start("ixSanityTransmission")
			net.WriteFloat(math.Clamp(strength or 0.5, 0, 1))
		net.Send(target)
	end
})

ix.command.Add("CharToggleSanity", {
	description = "@cmdCharToggleSanity",
	adminOnly = true,
	arguments = {ix.type.character},
	OnRun = function(self, client, character)
		local enabled = !PLUGIN:IsTracked(character)
		character:SetData("sanityEnabled", enabled)

		local target = character:GetPlayer()
		if IsValid(target) then
			target:SyncSanity()
		end

		return enabled and "@sanityTrackingOn" or "@sanityTrackingOff", character:GetName()
	end
})
