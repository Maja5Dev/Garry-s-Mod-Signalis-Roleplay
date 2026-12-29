-- the screen effects come with the health status, this is only the heartbeat

local HEARTBEAT_FROM = 40

local nextBeat = 0
local path, pitchMul

local function getPanic()
	for _, v in pairs(LocalHealthStatuses or {}) do
		if v.name == "panic" then
			return v.level or 0
		end
	end

	return 0
end

timer.Create("ixPanicHeartbeat", 0.05, 0, function()
	if nextBeat > CurTime() then return end

	local client = LocalPlayer()
	if !IsValid(client) or !client:Alive() then return end

	local level = getPanic()

	if level < HEARTBEAT_FROM then
		nextBeat = CurTime() + 0.25
		return
	end

	local fraction = (level - HEARTBEAT_FROM) / (100 - HEARTBEAT_FROM)

	if !path then
		path, pitchMul = KAHS_GetHeartbeatSound()
	end

	client:EmitSound(path, 45, (100 + 20 * fraction) * pitchMul, 0.3 + 0.5 * fraction)
	nextBeat = CurTime() + Lerp(fraction, 0.9, 0.42)
end)
