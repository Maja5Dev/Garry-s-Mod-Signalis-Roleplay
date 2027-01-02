local PLUGIN = PLUGIN

-- Measures how long the hooks of every addon take while the performance test runs, and can skip some of them

-- [event] = group that can be skipped by the test
local EVENTS = {
	Think = "other",
	Tick = "other",
	CreateMove = "other",
	PreRender = "other",
	RenderScene = "other",
	CalcView = "other",
	CalcViewModelView = "other",
	PrePlayerDraw = "other",
	PostPlayerDraw = "other",
	UpdateAnimation = "other",
	CalcMainActivity = "other",
	PreDrawOpaqueRenderables = "other",
	PostDraw2DSkyBox = "other",
	PreDrawEffects = "other",
	PostRender = "other",
	PostDrawOpaqueRenderables = "world",
	PostDrawTranslucentRenderables = "world",
	PreDrawHalos = "world",
	RenderScreenspaceEffects = "screen",
	HUDPaintBackground = "screen",
	HUDPaint = "screen",
	HUDDrawTargetID = "screen",
	DrawOverlay = "screen"
}

local entries = {}
-- time spent in hooks that were called by the current one, so nothing is counted twice
local nested = 0

local function finish(entry, start, before, ...)
	local time = SysTime() - start

	if (PLUGIN.bProfiling) then
		entry.time = entry.time + time - nested
	end

	nested = before + time

	return ...
end

local function wrap(event, callback, restore)
	local info = debug.getinfo(callback, "S")
	local entry = {event = event, source = info.short_src .. ":" .. info.linedefined, time = 0, restore = restore}

	entries[#entries + 1] = entry

	entry.wrapper = function(...)
		if (PLUGIN.skippedHooks == EVENTS[event]) then return end

		local before = nested
		nested = 0

		return finish(entry, SysTime(), before, callback(...))
	end

	return entry.wrapper
end

function PLUGIN:StartProfiler()
	entries = {}

	for event in pairs(EVENTS) do
		for plugin, callback in pairs(HOOKS_CACHE[event] or {}) do
			HOOKS_CACHE[event][plugin] = wrap(event, callback, function(entry)
				if (HOOKS_CACHE[event][plugin] == entry.wrapper) then
					HOOKS_CACHE[event][plugin] = callback
				end
			end)
		end

		for id, callback in pairs(table.Copy(hook.GetTable()[event] or {})) do
			-- the ones of panels and entities get removed together with them, so they are left alone
			if (isstring(id)) then
				hook.Add(event, id, wrap(event, callback, function(entry)
					if ((hook.GetTable()[event] or {})[id] == entry.wrapper) then
						hook.Add(event, id, callback)
					end
				end))
			end
		end

		for _, owner in ipairs({Schema, GAMEMODE}) do
			local callback = owner[event]

			if (callback) then
				owner[event] = wrap(event, callback, function()
					owner[event] = callback
				end)
			end
		end
	end
end

function PLUGIN:StopProfiler()
	self.skippedHooks = nil
	self.bProfiling = nil

	for _, entry in ipairs(entries) do
		entry:restore()
	end
end

function PLUGIN:PrintProfiler(frames)
	local total = 0

	for _, entry in ipairs(entries) do
		total = total + entry.time
	end

	table.sort(entries, function(a, b)
		return a.time > b.time
	end)

	print(string.format("Lua hooks take %.2f ms of every frame. The slowest ones:", total / frames * 1000))

	for i = 1, math.min(15, #entries) do
		local entry = entries[i]

		print(string.format("%6.3f ms  %-32s %s", entry.time / frames * 1000, entry.event, entry.source))
	end
end
