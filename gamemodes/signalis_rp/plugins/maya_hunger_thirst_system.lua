
PLUGIN.name = "Hunger & Thirst system"
PLUGIN.author = "Maya"
PLUGIN.description = "Adds hunger & thirst."
PLUGIN.license = [[meow]]

local HUNGER_DECAY_SPEED = 1000
local HUNGER_DECAY_AMOUNT = 1
local MAX_HUNGER = 200
local HUNGRY = 100
local VERY_HUNGRY = 50
local TOO_HUNGRY = 1

local THIRST_DECAY_SPEED = 125
local THIRST_DECAY_AMOUNT = 1
local MAX_THIRST = 200
local THIRSTY = 100
local VERY_THIRSTY = 50
local TOO_THIRSTY = 1

ix.config.Add("hungerThirstSystemEnabled", true, "Enable the hunger & thirst system", nil, {
	category = "Hunger And Thirst"
})

ix.config.Add("Hunger decay speed", HUNGER_DECAY_SPEED, "How often hunger decays (in seconds)", nil, {
	data = {min = 0, max = 10000},
	category = "Hunger And Thirst"
})
ix.config.Add("Hunger decay amount", HUNGER_DECAY_AMOUNT, "How much hunger decays, 0 disables the decay", nil, {
	data = {min = 0, max = 1000},
	category = "Hunger And Thirst"
})
ix.config.Add("Max hunger", MAX_HUNGER, "Amount of max hunger a player can have", nil, {
	data = {min = 1, max = 1000},
	category = "Hunger And Thirst"
})
ix.config.Add("Hungry", HUNGRY, "Amount of hunger to consider the player being hungry", nil, {
	data = {min = 0, max = 1000},
	category = "Hunger And Thirst"
})
ix.config.Add("Very hungry", VERY_HUNGRY, "Amount of hunger to consider the player being very hungry", nil, {
	data = {min = 0, max = 1000},
	category = "Hunger And Thirst"
})
ix.config.Add("Too hungry", TOO_HUNGRY, "Amount of hunger at which the player starts taking damage", nil, {
	data = {min = 0, max = 1000},
	category = "Hunger And Thirst"
})

ix.config.Add("Thirst decay speed", THIRST_DECAY_SPEED, "How often thirst decays (in seconds)", nil, {
	data = {min = 0, max = 10000},
	category = "Hunger And Thirst"
})
ix.config.Add("Thirst decay amount", THIRST_DECAY_AMOUNT, "How much thirst decays, 0 disables the decay", nil, {
	data = {min = 0, max = 1000},
	category = "Hunger And Thirst"
})
ix.config.Add("Max thirst", MAX_THIRST, "Amount of max thirst a player can have", nil, {
	data = {min = 1, max = 1000},
	category = "Hunger And Thirst"
})
ix.config.Add("Thirsty", THIRSTY, "Amount of thirst to consider the player being thirsty", nil, {
	data = {min = 0, max = 1000},
	category = "Hunger And Thirst"
})
ix.config.Add("Very thirsty", VERY_THIRSTY, "Amount of thirst to consider the player being very thirsty", nil, {
	data = {min = 0, max = 1000},
	category = "Hunger And Thirst"
})
ix.config.Add("Too thirsty", TOO_THIRSTY, "Amount of thirst at which the player starts taking damage", nil, {
	data = {min = 0, max = 1000},
	category = "Hunger And Thirst"
})

ix.config.Add("hungerThirstResetOnDeath", true, "Whether people respawn fed and hydrated", nil, {
	category = "Hunger And Thirst"
})

local player_meta = FindMetaTable("Player")

-- unsorted and gamemaster characters are off by default
local function isNeedEnabled(character, key)
	if !character then return false end

	local stored = character:GetData(key)
	if stored != nil then return stored end

	local faction = character:GetFaction()
	return faction != FACTION_UNSORTED and faction != FACTION_GAMEMASTER
end

function player_meta:IsHungerEnabled()
	return isNeedEnabled(self:GetCharacter(), "hungerEnabled")
end

function player_meta:IsThirstEnabled()
	return isNeedEnabled(self:GetCharacter(), "thirstEnabled")
end

function player_meta:GetMaxHunger()
	return ix.config.Get("Max hunger", MAX_HUNGER)
end

function player_meta:GetMaxThirst()
	return ix.config.Get("Max thirst", MAX_THIRST)
end

if SERVER then
	util.AddNetworkString("update_hunger")

	local HUNGER_MESSAGES = {
		"You are getting hungry...",
		"You are getting very hungry...",
		"Your stomach hurts..."
	}

	local THIRST_MESSAGES = {
		"You are getting thirsty...",
		"You are getting very thirsty...",
		"Your throat feels like sand..."
	}

	-- 0 is fine, 3 is the worst
	local function getTier(value, mild, very, too)
		if value <= too then return 3 end
		if value <= very then return 2 end
		if value <= mild then return 1 end
		return 0
	end

	local function getDrainRate(client, func, trait)
		local rpg = ix.haven and ix.haven.rpg
		local rate = rpg and rpg[func] and rpg[func](client:GetCharacter()) or 1

		-- from the traits plugin
		return client.GetTraitMultiplier and rate * client:GetTraitMultiplier(trait) or rate
	end

	local function getNextHungerCheck(client)
		return CurTime() + ix.config.Get("Hunger decay speed", HUNGER_DECAY_SPEED) / getDrainRate(client, "GetHungerDrainRateMult", "hunger") + math.random(-2, 5)
	end

	local function getNextThirstCheck(client)
		return CurTime() + ix.config.Get("Thirst decay speed", THIRST_DECAY_SPEED) / getDrainRate(client, "GetThirstDrainRateMult", "thirst") + math.random(-2, 5)
	end

	function player_meta:SyncHungerAndThirst()
		if self.hunger == nil or self.thirst == nil then return end

		net.Start("update_hunger")
			net.WriteInt(self.hunger, 16)
			net.WriteInt(self.thirst, 16)
			net.WriteBool(self:IsHungerEnabled())
			net.WriteBool(self:IsThirstEnabled())
		net.Send(self)
	end

	function player_meta:AddHunger(amount)
		if self.hunger == nil then self:ResetHungerAndThirst() end

		self.hunger = math.Clamp(self.hunger - amount, 0, self:GetMaxHunger())
		self:SyncHungerAndThirst()
	end

	function player_meta:AddThirst(amount)
		if self.thirst == nil then self:ResetHungerAndThirst() end

		self.thirst = math.Clamp(self.thirst - amount, 0, self:GetMaxThirst())
		self:SyncHungerAndThirst()
	end

	function player_meta:ResetHungerAndThirst()
		self.hunger = self:GetMaxHunger()
		self.thirst = self:GetMaxThirst()
		self.hungerTier = 0
		self.thirstTier = 0
		self:SyncHungerAndThirst()
	end

	local function niceTime(seconds)
		local minutes = math.floor(seconds / 60)
		local hours = math.floor(minutes / 60)
		local days = math.floor(hours / 24)

		if days > 0 then
			return days .. " days, " .. hours % 24 .. " hours, " .. minutes % 60 .. " minutes, " .. seconds % 60 .. " seconds"
		elseif hours > 0 then
			return hours .. " hours, " .. minutes % 60 .. " minutes, " .. seconds % 60 .. " seconds"
		elseif minutes > 0 then
			return minutes .. " minutes, " .. seconds % 60 .. " seconds"
		else
			return seconds .. " seconds"
		end
	end

	-- lua_run SanityCheckHungerAndThirstSystem()
	function SanityCheckHungerAndThirstSystem()
		local hungerDecaySpeed = ix.config.Get("Hunger decay speed", HUNGER_DECAY_SPEED)
		local hungerDecayAmount = ix.config.Get("Hunger decay amount", HUNGER_DECAY_AMOUNT)
		local hungry = ix.config.Get("Hungry", HUNGRY)
		local veryHungry = ix.config.Get("Very hungry", VERY_HUNGRY)
		local tooHungry = ix.config.Get("Too hungry", TOO_HUNGRY)
		local maxHunger = ix.config.Get("Max hunger", MAX_HUNGER)

		print("Time to be hungry: " .. niceTime(((maxHunger - hungry) / hungerDecayAmount) * hungerDecaySpeed) .. ".")
		print("Time to be very hungry: " .. niceTime(((maxHunger - veryHungry) / hungerDecayAmount) * hungerDecaySpeed) .. ".")
		print("Time to be too hungry: " ..  niceTime(((maxHunger - tooHungry) / hungerDecayAmount) * hungerDecaySpeed) .. ".")
		print("Time to lose all hunger: " .. niceTime((maxHunger / hungerDecayAmount) * hungerDecaySpeed) .. ".")

		local thirstDecaySpeed = ix.config.Get("Thirst decay speed", THIRST_DECAY_SPEED)
		local thirstDecayAmount = ix.config.Get("Thirst decay amount", THIRST_DECAY_AMOUNT)
		local maxThirst = ix.config.Get("Max thirst", MAX_THIRST)
		local thirsty = ix.config.Get("Thirsty", THIRSTY)
		local veryThirsty = ix.config.Get("Very thirsty", VERY_THIRSTY)
		local tooThirsty = ix.config.Get("Too thirsty", TOO_THIRSTY)

		print("")
		print("Time to be thirsty: " .. niceTime(((maxThirst - thirsty) / thirstDecayAmount) * thirstDecaySpeed) .. ".")
		print("Time to be very thirsty: " .. niceTime(((maxThirst - veryThirsty) / thirstDecayAmount) * thirstDecaySpeed) .. ".")
		print("Time to be too thirsty: " .. niceTime(((maxThirst - tooThirsty) / thirstDecayAmount) * thirstDecaySpeed) .. ".")
		print("Time to lose all thirst: " .. niceTime((maxThirst / thirstDecayAmount) * thirstDecaySpeed) .. ".")
	end

	local function dealNeedDamage(client, damageType)
		-- already downed by the healing system, it can't get worse
		if client.kahsDowned then return end

		client:SetHealth(client:Health() - 1)

		-- kill when hp low
		if client:Health() < 2 then
			local fdmginfo = DamageInfo()
			fdmginfo:SetDamage(20)
			fdmginfo:SetAttacker(client)
			fdmginfo:SetDamageType(damageType)
			client:TakeDamageInfo(fdmginfo)
		end
	end

	local nextNeedsCheck = 0

	function HandleHungerAndThirst()
		-- everything in here takes at least a second, no need to look every tick
		if nextNeedsCheck > CurTime() then return end
		nextNeedsCheck = CurTime() + 0.1

		if !ix.config.Get("hungerThirstSystemEnabled", true) then return end

		for _, v in ipairs(player.GetAll()) do
			if v and IsValid(v) and v:Alive() and v:Team() != TEAM_SPECTATOR and v:Team() != FACTION_STAFF and v:Team() != FACTION_ADMIN then
				local hungerEnabled = v:IsHungerEnabled()
				local thirstEnabled = v:IsThirstEnabled()

				if !hungerEnabled and !thirstEnabled then continue end

				if v.hunger == nil or v.thirst == nil then
					v:ResetHungerAndThirst()
				end

				v.nextHungerCheck = v.nextHungerCheck or getNextHungerCheck(v)
				v.nextThirstCheck = v.nextThirstCheck or getNextThirstCheck(v)
				v.nextHungerUpdate = v.nextHungerUpdate or CurTime() + 1

				if hungerEnabled and v.nextHungerCheck < CurTime() then
					v.nextHungerCheck = getNextHungerCheck(v)

					local tooHungry = ix.config.Get("Too hungry", TOO_HUNGRY)
					local tier = getTier(v.hunger, ix.config.Get("Hungry", HUNGRY), ix.config.Get("Very hungry", VERY_HUNGRY), tooHungry)

					if tier > (v.hungerTier or 0) then
						v:PrintMessage(HUD_PRINTTALK, HUNGER_MESSAGES[tier])
					end
					v.hungerTier = tier

					if v.hunger <= tooHungry then
						dealNeedDamage(v, DMG_CLUB)
					end

					v.hunger = math.max(v.hunger - ix.config.Get("Hunger decay amount", HUNGER_DECAY_AMOUNT), 0)
				end

				if thirstEnabled and v.nextThirstCheck < CurTime() then
					v.nextThirstCheck = getNextThirstCheck(v)

					local tooThirsty = ix.config.Get("Too thirsty", TOO_THIRSTY)
					local tier = getTier(v.thirst, ix.config.Get("Thirsty", THIRSTY), ix.config.Get("Very thirsty", VERY_THIRSTY), tooThirsty)

					if tier > (v.thirstTier or 0) then
						v:PrintMessage(HUD_PRINTTALK, THIRST_MESSAGES[tier])
					end
					v.thirstTier = tier

					if v.thirst <= tooThirsty then
						dealNeedDamage(v, DMG_ENERGYBEAM)
					end

					v.thirst = math.max(v.thirst - ix.config.Get("Thirst decay amount", THIRST_DECAY_AMOUNT), 0)
				end

				if v.nextHungerUpdate < CurTime() then
					v:SyncHungerAndThirst()
					v.nextHungerUpdate = CurTime() + 1
				end
			end
		end
	end
	hook.Add("Tick", "HandleHungerAndThirst", HandleHungerAndThirst)

	-- helix restores the saved hunger and thirst right after this, in PlayerLoadout
	function PLUGIN:PlayerLoadedCharacter(client, character, lastCharacter)
		if !ix.config.Get("hungerThirstSystemEnabled", true) then return end

		client:ResetHungerAndThirst()
		client.nextHungerCheck = nil
		client.nextThirstCheck = nil
		client.nextHungerUpdate = 0
	end

	-- helix goes back to the last saved values when they respawn, so those have to change too
	function PLUGIN:PlayerDeath(client)
		local character = client:GetCharacter()
		if !character or !ix.config.Get("hungerThirstSystemEnabled", true) then return end

		if ix.config.Get("hungerThirstResetOnDeath", true) then
			client:ResetHungerAndThirst()
		end

		character:SetData("hunger", client.hunger, true)
		character:SetData("thirst", client.thirst, true)
	end
end

if CLIENT then
	our_hunger = MAX_HUNGER
	our_thirst = MAX_THIRST
	our_hungerEnabled = true
	our_thirstEnabled = true

	net.Receive("update_hunger", function(len)
		our_hunger = net.ReadInt(16)
		our_thirst = net.ReadInt(16)
		our_hungerEnabled = net.ReadBool()
		our_thirstEnabled = net.ReadBool()

		if ix.haven and ix.haven.bars and ix.haven.bars.RefreshHudBars then
			ix.haven.bars.RefreshHudBars(true)
		end
	end)

	-- returning false hides the bar
	ix.bar.Add(function()
		if !ix.config.Get("hungerThirstSystemEnabled", true) or !our_hungerEnabled then return false end
		return math.Clamp(our_hunger / LocalPlayer():GetMaxHunger(), 0, 1)
	end, Color(59, 194, 25), 4, "hunger")

	ix.bar.Add(function()
		if !ix.config.Get("hungerThirstSystemEnabled", true) or !our_thirstEnabled then return false end
		return math.Clamp(our_thirst / LocalPlayer():GetMaxThirst(), 0, 1)
	end, Color(24, 192, 214), 5, "thirst")
end

ix.command.Add("CharToggleHunger", {
	description = "Toggle whether a character's hunger is tracked.",
	adminOnly = true,
	arguments = {ix.type.character},
	OnRun = function(self, client, character)
		local enabled = !isNeedEnabled(character, "hungerEnabled")
		local status = enabled and "enabled" or "disabled"
		character:SetData("hungerEnabled", enabled)

		local target = character:GetPlayer()
		if IsValid(target) then
			target.nextHungerCheck = nil
			target:SyncHungerAndThirst()
			target:Notify("Your hunger has been " .. status .. ".")
		end

		return "Hunger tracking " .. status .. " for " .. character:GetName() .. "."
	end
})

ix.command.Add("CharToggleThirst", {
	description = "Toggle whether a character's thirst is tracked.",
	adminOnly = true,
	arguments = {ix.type.character},
	OnRun = function(self, client, character)
		local enabled = !isNeedEnabled(character, "thirstEnabled")
		local status = enabled and "enabled" or "disabled"
		character:SetData("thirstEnabled", enabled)

		local target = character:GetPlayer()
		if IsValid(target) then
			target.nextThirstCheck = nil
			target:SyncHungerAndThirst()
			target:Notify("Your thirst has been " .. status .. ".")
		end

		return "Thirst tracking " .. status .. " for " .. character:GetName() .. "."
	end
})



/*
great foods:
ration_k4 1200kj 70
chicken_wrap 70
sandwich 65
ration_f99 900kj 65
ration_c 800kj 60
tritip_cooked 70
steak_cooked (normal sized steak) 60

good foods:
chicken_leg_cooked 40
ration_s 400kj 40
bread 40
cheese 40
fish_steak 35
melon 30
bacon_cooked 25
toast 25

melon_slice 15
corn 15
bellpepper 15
orange 15

tomato 10
bread_slice 10
cheese_slice 10

meh foods:
lettuce 5

raw foods (bad):
steak_raw 25
meat_raw 90
bacon_raw 13
fish_bass_raw 30
*/
