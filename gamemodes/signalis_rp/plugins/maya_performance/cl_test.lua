local PLUGIN = PLUGIN

-- Hides one kind of thing after another and measures how much faster the game gets, to see what's worth optimizing

local WAIT = 0.5
local DURATION = 1.5

local function isProp(class)
	return class:sub(1, 5) == "prop_" or class:sub(1, 3) == "ix_" or class:sub(1, 3) == "et_"
end

local function byClass(filter)
	return function(bHide)
		for _, entity in ents.Iterator() do
			if (bHide and !entity:GetNoDraw() and filter(entity, entity:GetClass())) then
				entity.ixTestHidden = true
				entity:SetNoDraw(true)
			elseif (!bHide and entity.ixTestHidden) then
				entity.ixTestHidden = nil
				entity:SetNoDraw(entity:GetNW2Bool("ixServerHidden"))
			end
		end
	end
end

-- not saved, so quitting in the middle of it doesn't change the settings
local function byOption(key)
	local old

	return function(bHide)
		if (bHide) then
			old = ix.option.Get(key, 1)
			ix.option.Set(key, 0, true)
		else
			ix.option.Set(key, old, true)
		end
	end
end

-- these need sv_cheats, without it the step is left out
local function byConVar(name)
	return function(bHide)
		RunConsoleCommand(name, bHide and "0" or "1")
	end
end

local function bySkipping(group)
	return function(bHide)
		PLUGIN.skippedHooks = bHide and group or nil
	end
end

local function isOther(entity, class)
	return !isProp(class) and class != "env_sprite" and !class:find("^func_door") and !entity:IsPlayer()
		and !entity:IsWeapon() and class != "viewmodel"
end

local STEPS = {
	{"Nothing hidden"},
	{"Small lights (env_sprite)", byClass(function(_, class) return class == "env_sprite" end)},
	{"Doors", byClass(function(_, class) return class:find("^func_door") != nil end)},
	{"Props, items and machines", byClass(function(_, class) return isProp(class) end)},
	{"People and their weapons", byClass(function(entity) return entity:IsPlayer() or entity:IsWeapon() end)},
	{"Everything else", byClass(isOther)},
	{"Weapon in your hands", function(bHide) PLUGIN.bHideViewModel = bHide end},
	{"Lamp shadows", byOption("graphicsShadows")},
	{"Ambient occlusion", byOption("graphicsOcclusion")},
	{"Lua drawing in the world", bySkipping("world")},
	{"HUD and screen effects", bySkipping("screen")},
	{"Props built into the map", byConVar("r_drawstaticprops"), true},
	{"r_drawentities 0", byConVar("r_drawentities"), true},
	{"Nothing hidden again"},
	{"With the performance plugin", function(bHide) PLUGIN.bTesting = !bHide end}
}

local step, stepStart, frames, measureStart
local base
local luaFrames

local startStep

function startStep(index)
	if (STEPS[index] and STEPS[index][3] and !GetConVar("sv_cheats"):GetBool()) then
		print(string.format("%-30s skipped, it needs sv_cheats 1", STEPS[index][1]))

		return startStep(index + 1)
	end

	step = index
	stepStart = SysTime()
	measureStart = nil

	if (STEPS[index] and STEPS[index][2]) then
		STEPS[index][2](true)
	end
end

local function endStep()
	local name, toggle = STEPS[step][1], STEPS[step][2]
	local time = (SysTime() - measureStart) / frames * 1000

	if (!base) then
		base = time
		luaFrames = frames
		PLUGIN.bProfiling = nil
	end

	print(string.format("%-30s %6.2f ms %5.0f fps   saves %5.2f ms", name, time, 1000 / time, base - time))

	if (toggle) then
		toggle(false)
	end
end

function PLUGIN:PreDrawViewModel()
	if (self.bHideViewModel) then
		return true
	end
end

function PLUGIN:PreRender()
	if (!step) then return end

	local time = SysTime()

	if (!measureStart) then
		if (time - stepStart > WAIT) then
			measureStart = time
			frames = 0
			-- only the first step has everything in it
			self.bProfiling = step == 1
		end

		return
	end

	frames = frames + 1

	if (time - measureStart < DURATION) then return end

	endStep()

	if (STEPS[step + 1]) then
		startStep(step + 1)
	else
		step = nil
		self.bTesting = nil
		self:StopProfiler()
		self:PrintProfiler(luaFrames)
		print("mat_queue_mode " .. GetConVar("mat_queue_mode"):GetString() .. ", gmod_mcore_test " .. GetConVar("gmod_mcore_test"):GetString())
		print("Done.")
	end
end

concommand.Add("ix_performance_test", function()
	if (step) then return end

	base = nil
	PLUGIN.bTesting = true

	print("Close the console and stand still for " .. math.ceil(#STEPS * (WAIT + DURATION)) .. " seconds.")
	print("fps_max is " .. GetConVar("fps_max"):GetString() .. ", the numbers are only right if the FPS stay below it and VSync is off.")

	PLUGIN:StartProfiler()
	startStep(1)
end)
